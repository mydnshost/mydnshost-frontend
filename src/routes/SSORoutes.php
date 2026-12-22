<?php
	/**
	 * Routes for sending users to an SSO provider, and for when they come back.
	 *
	 * These need to exist whether or not anyone is logged in, as they are used
	 * for logging in as well as by people who already are.
	 */
	class SSORoutes {
		/** How long (seconds) to remember that we sent someone away for. */
		const STATE_TTL = 900;

		/**
		 * Send the user to a provider.
		 *
		 * @param $provider ID of provider.
		 * @param $purpose What this is for: `login`, `link`, `reauth` or `elevate`
		 * @param $redirect (Optional) Page to go to afterwards.
		 * @param $popup (Optional) Is this happening in a popup?
		 */
		private function start($displayEngine, $api, $provider, $purpose, $redirect = NULL, $popup = false) {
			$result = $api->startSSO($provider, $purpose);

			if (!isset($result['response']['url'])) {
				$this->fail($displayEngine, $purpose, $this->getError($result), $redirect, $popup);
				return;
			}

			// Remember what we sent them for, so that we only do anything when
			// they come back from something that this browser started. There
			// can be a few on the go if there are multiple tabs open.
			$states = array_filter(session::get('sso_states', []), function($s) { return $s['time'] > time() - self::STATE_TTL; });
			$states[$result['response']['state']] = ['time' => time(), 'provider' => $provider, 'purpose' => $purpose, 'redirect' => $redirect, 'popup' => $popup];
			session::set('sso_states', array_slice($states, -5, NULL, true));

			header('Location: ' . $result['response']['url']);
		}

		private function getError($result) {
			$error = isset($result['error']) ? $result['error'] : 'Unknown error.';
			if (!empty($result['errorData'])) {
				$error .= ' ' . (is_array($result['errorData']) ? implode(' ', $result['errorData']) : $result['errorData']);
			}

			return $error;
		}

		private function fail($displayEngine, $purpose, $error, $redirect = NULL, $popup = false) {
			if ($popup) {
				$this->displayPopup($displayEngine, ['error' => $error]);
				return;
			}

			$titles = ['link' => 'Unable to link account', 'reauth' => 'Unable to re-authenticate', 'elevate' => 'Elevation failed'];
			$displayEngine->flash('error', isset($titles[$purpose]) ? $titles[$purpose] : 'Login Error', $error);

			if (!session::isLoggedIn()) { $redirect = '/login'; }
			header('Location: ' . $displayEngine->getURL($redirect !== NULL ? $redirect : '/'));
		}

		private function displayPopup($displayEngine, $vars) {
			foreach ($vars as $k => $v) { $displayEngine->setVar($k, $v); }
			$displayEngine->displayRaw('sso_popup.tpl');
		}

		/**
		 * Get where to go afterwards from a URL we have been given, making
		 * sure that it is somewhere on this site.
		 *
		 * @return Path relative to our base path, or NULL.
		 */
		private function getRedirect($displayEngine, $url) {
			$bits = is_string($url) ? parse_url($url) : FALSE;
			if ($bits === FALSE || !isset($bits['path'])) { return NULL; }

			$path = preg_replace('#^' . preg_quote($displayEngine->getBasePath(), '#') . '#', '/', $bits['path']);
			$path = '/' . ltrim(str_replace('\\', '/', $path), '/');
			if (isset($bits['query'])) { $path .= '?' . $bits['query']; }

			return preg_match('/[\x00-\x1f]/', $path) ? NULL : $path;
		}

		public function addRoutes($router, $displayEngine, $api) {
			$router->get('/sso/([^/]+)/login', function($provider) use ($displayEngine, $api) {
				if (session::isLoggedIn()) {
					$displayEngine->flash('warning', 'Login failed', 'You are already logged in.');
					header('Location: ' . $displayEngine->getURL('/'));
					return;
				}

				$this->start($displayEngine, $api, $provider, 'login');
			});

			$router->post('/sso/([^/]+)/link', function($provider) use ($displayEngine, $api) {
				if (!session::isLoggedIn() || !session::checkAuthTime()) {
					$this->fail($displayEngine, 'link', 'You must reauthenticate to link your account.', '/profile');
					return;
				}

				$this->start($displayEngine, $api, $provider, 'link', '/profile');
			});

			$router->get('/sso/([^/]+)/(reauth|elevate)', function($provider, $purpose) use ($displayEngine, $api) {
				$popup = $purpose == 'elevate' && isset($_GET['popup']);
				$redirect = $this->getRedirect($displayEngine, isset($_GET['redirect']) ? $_GET['redirect'] : NULL);
				if ($redirect === NULL) { $redirect = ($purpose == 'elevate') ? '/admin/domains' : '/profile'; }

				if (!session::isLoggedIn()) {
					$this->fail($displayEngine, $purpose, 'You are not logged in.', NULL, $popup);
					return;
				}

				$this->start($displayEngine, $api, $provider, $purpose, $redirect, $popup);
			});

			$router->get('/sso/([^/]+)/callback', function($provider) use ($displayEngine, $api) {
				$state = isset($_GET['state']) && is_string($_GET['state']) ? $_GET['state'] : '';
				$states = session::get('sso_states', []);

				if (!isset($states[$state]) || $states[$state]['provider'] !== $provider || $states[$state]['time'] <= time() - self::STATE_TTL) {
					$this->fail($displayEngine, 'login', 'That took too long or was started somewhere else, please try again.');
					return;
				}

				$started = $states[$state];
				unset($states[$state]);
				session::set('sso_states', $states);

				$purpose = $started['purpose'];
				$redirect = $started['redirect'];
				$popup = $started['popup'];

				if ($purpose == 'login' && session::isLoggedIn()) {
					// Probably from another tab.
					header('Location: ' . $displayEngine->getURL('/'));
					return;
				}

				if (!isset($_GET['code']) || !is_string($_GET['code'])) {
					$error = 'The login was cancelled or refused.';
					if (isset($_GET['error_description']) && is_string($_GET['error_description'])) { $error .= ' (' . $_GET['error_description'] . ')'; }

					$this->fail($displayEngine, $purpose, $error, $redirect, $popup);
					return;
				}

				$result = $api->finishSSO($provider, $purpose, $state, $_GET['code']);
				if (!isset($result['response']) || isset($result['error'])) {
					$this->fail($displayEngine, $purpose, $this->getError($result), $redirect, $popup);
					return;
				}
				$result = $result['response'];

				if ($purpose == 'login' || $purpose == 'link') {
					if (!empty($result['emailconflict'])) {
						$displayEngine->flash('warning', 'Email address', 'Your email address could not be changed to ' . $result['emailconflict'] . ' as it is being used by another account.');
					}
				}

				if ($purpose == 'login') {
					$displayEngine->flash('success', 'Success!', $result['linked'] && !$result['created'] ? 'You are now logged in, and will need to log in this way from now on.' : 'You are now logged in.');
					startLoginSession($result['token']);
					header('Location: ' . $displayEngine->getURL(takeWantedPage()));
				} else if ($purpose == 'link') {
					// Whatever we were logged in with before no longer works.
					setLoginToken($result['token']);
					session::set('lastAuthTime', time());
					$displayEngine->flash('success', 'Success!', 'Your account has been linked, and you will need to log in this way from now on.');
					header('Location: ' . $displayEngine->getURL($redirect));
				} else if ($purpose == 'reauth') {
					session::set('lastAuthTime', time());
					$displayEngine->flash('success', '', 'You have successfully re-authenticated.');
					header('Location: ' . $displayEngine->getURL($redirect));
				} else if ($purpose == 'elevate') {
					session::set('adminToken', $result['admintoken']);
					session::set('adminTokenExpiry', $result['expires']);

					if ($popup) {
						$this->displayPopup($displayEngine, ['expires' => $result['expires']]);
					} else {
						$displayEngine->flash('success', '', 'Admin elevation successful.');
						header('Location: ' . $displayEngine->getURL($redirect));
					}
				}
			});
		}
	}
