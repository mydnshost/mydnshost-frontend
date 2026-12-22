<?php
	class AuthedRoutes {

		public function addRoutes($router, $displayEngine, $api) {

			$router->get('/logout', function() use ($displayEngine) {
				$displayEngine->flash('success', 'Success!', 'You have been logged out.');

				session::clear();
				session::setCurrentUser(null);

				header('Location: ' . $displayEngine->getURL('/'));
				return;
			});


			$router->get('/login', function() use ($displayEngine) {
				$displayEngine->flash('warning', 'Login failed', 'You are already logged in.');
				header('Location: ' . $displayEngine->getURL('/'));
				return;
			});

			$router->post('/login', function() use ($displayEngine) {
				$displayEngine->flash('warning', 'Login failed', 'You are already logged in.');
				header('Location: ' . $displayEngine->getURL('/'));
				return;
			});

			$router->get('/impersonate/cancel', function() use ($displayEngine, $api) {
				$person = session::getCurrentUser();
				$displayEngine->flash('info', '', 'You are no longer impersonating: ' . $person['user']['realname'] . ' (' . $person['user']['email'] . ')');

				session::clear(['logindata', 'DisplayEngine::Flash', 'csrftoken', 'adminToken', 'adminTokenExpiry']);

				header('Location: ' . $displayEngine->getURL('/admin/users'));
				return;
			});

			// Pages that let a passkey be used are given a challenge for it
			// when they load, this gets them a new one if that has expired.
			$router->get('/webauthn/(reauth|delete)\.json', function($purpose) use ($displayEngine, $api) {
				header('Content-Type: application/json');

				$options = $api->getWebAuthnChallenge($purpose);
				if ($options !== NULL) {
					echo json_encode(['options' => $options]);
				} else {
					echo json_encode(['error' => 'Unable to get challenge.']);
				}
			});

			$router->post('/checkauth', function() use ($router, $displayEngine, $api) {
				$pass = isset($_POST['pass']) ? $_POST['pass'] : '';
				$key = isset($_POST['key']) ? $_POST['key'] : NULL;
				$webauthn = isset($_POST['webauthn']) && !empty($_POST['webauthn']) ? json_decode($_POST['webauthn'], true) : NULL;

				$user = session::getCurrentUser();
				if (isset($webauthn['challengeId']) && isset($webauthn['credential'])) {
					// A passkey that has verified them is as good as a password.
					if ($api->verifyWebAuthn($webauthn['challengeId'], $webauthn['credential'])) {
						session::set('lastAuthTime', time());
						$displayEngine->flash('success', '', 'You have successfully re-authenticated.');
					} else {
						session::remove('lastAuthTime');
						$displayEngine->flash('error', 'Invalid passkey', 'That passkey was not accepted.');
					}
				} else if (isset($user['user'])) {
					$testApi = clone $api;
					$testApi->setAuthUserPass($user['user']['email'], $pass, $key);

					// This needs to be their password. The API will also take
					// an API key in place of one, which doesn't show that they
					// are who logged in.
					$testUser = $testApi->getUserData();
					$result = $testUser !== NULL && !isset($testUser['user']['key']);

					if (!$result && $key === NULL) {
						$last = $testApi->getLastResponse();
						$err = isset($last['errorData'][0]) ? $last['errorData'][0] : (isset($last['errorData']) ? $last['errorData']: '');

						if ($err == '2FA key required.') {
							$result = true;
						}
					}

					if ($result) {
						session::set('lastAuthTime', time());
						$displayEngine->flash('success', '', 'You have successfully re-authenticated.');
					} else {
						session::remove('lastAuthTime');
						$displayEngine->flash('error', 'Incorrect password', 'You provided the wrong password.');
					}
				} else {
					session::remove('lastAuthTime');
					$displayEngine->flash('error', 'Invalid session type.', 'You can not re-authenticate this session.');
				}

				$redirect = isset($_POST['redirect']) ? $_POST['redirect'] : '/';
				header('Location: ' . $displayEngine->getURL($redirect));
				return;
			});

			$router->post('/unauth', function() use ($router, $displayEngine, $api) {
				session::remove('lastAuthTime');
				$displayEngine->flash('success', '', 'You have now de-authenticated.');
				$redirect = isset($_POST['redirect']) ? $_POST['redirect'] : '/';
				header('Location: ' . $displayEngine->getURL($redirect));
				return;
			});

		}
	}
