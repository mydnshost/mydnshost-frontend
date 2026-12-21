<?php
	class NotAuthedRoutes {

		public function addRoutes($router, $displayEngine, $api) {

			$router->get('/login', function() use ($displayEngine) {
				$displayEngine->setTitle('login');
				$displayEngine->setPageID('login');
				$displayEngine->display('login.tpl');
			});

			$router->get('/2fa', function() use ($displayEngine) {
				$displayEngine->setTitle('2fa');
				$displayEngine->setPageID('2fa');

				if (isset($_COOKIE['MYDNSHOST_2FA_SAVED_DEVICE'])) {
					$deviceData = json_decode($_COOKIE['MYDNSHOST_2FA_SAVED_DEVICE'], true);
					if (isset($deviceData['name'])) {
						$displayEngine->setVar('devicename', $deviceData['name']);
					}
				}

				if (session::exists('2fa_push')) {
					$displayEngine->setVar('twofactor_push', session::get('2fa_push'));
				}

				if (session::exists('2fa_code')) {
					$displayEngine->setVar('twofactor_code', session::get('2fa_code'));
				}

				if (session::exists('2fa_webauthn')) {
					// Challenges last 5 minutes, let the page know how long
					// it can keep using this one for.
					$webauthn = session::get('2fa_webauthn');
					$webauthn['remaining'] = 270 - (time() - $webauthn['time']);
					$displayEngine->setVar('twofactor_webauthn', $webauthn);
				}

				$displayEngine->display('2fa.tpl');
			});

			$router->get('/2fa_webauthn.json', function() use ($displayEngine, $api) {
				header('Content-Type: application/json');

				$options = NULL;
				if (session::exists('lastlogin')) {
					$lastAttempt = session::get('lastlogin');

					$options = $api->getWebAuthnLoginChallenge($lastAttempt['user'], $lastAttempt['pass']);
				}

				if ($options !== NULL) {
					session::set('2fa_webauthn', ['options' => $options, 'time' => time()]);
					echo json_encode(['options' => $options]);
				} else {
					echo json_encode(['error' => 'Unable to get challenge.']);
				}
			});

			$router->get('/login/passkey.json', function() use ($displayEngine, $api) {
				header('Content-Type: application/json');

				$options = $api->getPasskeyChallenge();
				if ($options !== NULL) {
					// Remember which challenges we asked for, so that we only
					// log in with an answer to one of them and not with one
					// that somebody else has got us to submit. There can be a
					// few on the go if there are multiple tabs open.
					$challenges = array_filter(session::get('passkey_challenges', []), function($time) { return $time > time() - 300; });
					$challenges[$options['challengeId']] = time();
					session::set('passkey_challenges', array_slice($challenges, -5, NULL, true));

					echo json_encode(['options' => $options]);
				} else {
					echo json_encode(['error' => 'Unable to get challenge.']);
				}
			});

			$router->get('/2fa_push.json', function() use ($displayEngine, $api) {
				if (session::exists('lastlogin')) {
					$lastAttempt = session::get('lastlogin');

					$user = $lastAttempt['user'];
					$pass = $lastAttempt['pass'];

					$result = $api->doAuth2FAPush($user, $pass);

					if (isset($result['pushcode'])) {
						header('Content-Type: application/json');
						echo json_encode(['pushcode' => $result['pushcode']]);
						return TRUE;
					}
				}

				return FALSE;
			});

			$router->post('/login', function() use ($displayEngine, $api) {
				$lastAttempt = session::exists('lastlogin') ? session::get('lastlogin') : [];
				session::remove('lastlogin');
				session::remove('2fa_code');
				session::remove('2fa_webauthn');
				$webauthn = NULL;
				$passkey = isset($_POST['passkey']) && !empty($_POST['passkey']) ? json_decode($_POST['passkey'], true) : NULL;
				$user = $pass = $key = NULL;

				// Only accept an answer to a passkey challenge that we asked
				// for, and only once.
				$challenges = session::get('passkey_challenges', []);
				if (isset($passkey['challengeId']) && is_string($passkey['challengeId']) && isset($challenges[$passkey['challengeId']])) {
					unset($challenges[$passkey['challengeId']]);
					session::set('passkey_challenges', $challenges);
				} else {
					$passkey = NULL;
				}

				if (isset($passkey['challengeId']) && isset($passkey['credential'])) {
					// Logging in with just a passkey, which tells us who it is.
				} else if (isset($_POST['2fakey']) && isset($lastAttempt['user']) && isset($lastAttempt['pass'])) {
					$user = $lastAttempt['user'];
					$pass = $lastAttempt['pass'];

					$key = $_POST['2fakey'];
					if (isset($_POST['webauthn']) && !empty($_POST['webauthn'])) {
						$webauthn = json_decode($_POST['webauthn'], true);
					}

					if (isset($_POST['savedevice'])) {
						if (isset($_POST['devicename']) && !empty($_POST['devicename'])) {
							$api->setDeviceName($_POST['devicename']);
						} else {
							$api->setDeviceName('.');
						}
					}
				} else if (isset($_POST['user']) && isset($_POST['pass'])) {
					$user = $_POST['user'];
					$pass = $_POST['pass'];
					$key = '';
				} else {
					$displayEngine->flash('error', 'Login Error', 'There was an error with the details provided.');
					session::clear(['DisplayEngine::Flash', 'wantedPage']);
					header('Location: ' . $displayEngine->getURL('/login'));
					return;
				}

				if ($user === NULL) {
					$jwttoken = $api->passkeyLogin($passkey['challengeId'], $passkey['credential']);
				} else {
					if (isset($webauthn['challengeId']) && isset($webauthn['credential'])) {
						$api->setAuthUserPassWebAuthn($user, $pass, $webauthn['challengeId'], $webauthn['credential']);
					} else {
						$api->setAuthUserPass($user, $pass, $key);
					}
					$jwttoken = $api->getJWTToken();
				}

				if ($jwttoken !== NULL) {
					$lr = $api->getLastResponse();

					if (isset($lr['device_id']) || isset($lr['device_name'])) {
						$deviceData = [];

						if (isset($lr['device_id'])) { $deviceData['id'] = $lr['device_id']; }
						if (isset($lr['device_name'])) { $deviceData['name'] = $lr['device_name']; }

						setcookie('MYDNSHOST_2FA_SAVED_DEVICE', json_encode($deviceData), (time() + (60 * 60 * 24 * 31)));
					}

					$displayEngine->flash('success', 'Success!', 'You are now logged in.');

					$tokenData = parseJWT($jwttoken);

					session::set('logindata', ['type' => 'jwt', 'token' => $jwttoken, 'expires' => $tokenData['exp']]);
					session::set('csrftoken', genUUID());

					if (session::exists('wantedPage')) {
						header('Location: ' . $displayEngine->getURL(session::get('wantedPage')));
						session::remove('wantedPage');
					} else {
						header('Location: ' . $displayEngine->getURL('/'));
					}
					return;
				} else {
					$lr = $api->getLastResponse();

					session::setCurrentUser(null);
					if (isset($lr['login_error']) && $lr['login_error'] == '2fa_required' && isset($_POST['user']) && isset($_POST['pass'])) {
						if (isset($lr['2fa_push'])) {
							session::set('2fa_push', true);
						} else {
							session::remove('2fa_push');
						}

						// Do they have anything that they can type a code in from?
						if (isset($lr['2fa_code'])) {
							session::set('2fa_code', true);
						} else {
							session::remove('2fa_code');
						}

						session::set('lastlogin', $_POST);

						// If they can use a security key or passkey, get the
						// challenge for it now so that the 2FA page can offer
						// it straight away.
						$options = isset($lr['2fa_webauthn']) ? $api->getWebAuthnLoginChallenge($user, $pass) : NULL;
						if ($options !== NULL) {
							session::set('2fa_webauthn', ['options' => $options, 'time' => time()]);
						}

						header('Location: ' . $displayEngine->getURL('/2fa'));
					} else if ($user === NULL) {
						if (isset($lr['errorData']) && !empty($lr['errorData'])) {
							$displayEngine->flash('error', 'Login Error', 'There was an error logging in: ' . (is_array($lr['errorData']) ? implode("\n", $lr['errorData']) : $lr['errorData']));
						} else {
							$displayEngine->flash('error', 'Login Error', 'That passkey was not accepted.');
						}

						session::clear(['DisplayEngine::Flash', 'wantedPage']);
						header('Location: ' . $displayEngine->getURL('/login'));
					} else {
						if (isset($lr['errorData'])) {
							$displayEngine->flash('error', 'Login Error', 'There was an error with the details provided: ' . (is_array($lr['errorData']) ? implode("\n", $lr['errorData']) : $lr['errorData']));
						} else {
							$displayEngine->flash('error', 'Login Error', 'There was an error with the details provided.');
						}

						session::clear(['DisplayEngine::Flash', 'wantedPage']);
						header('Location: ' . $displayEngine->getURL('/login'));
					}

					return;
				}
			});
		}
	}
