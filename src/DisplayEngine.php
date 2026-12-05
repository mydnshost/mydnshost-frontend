<?php

	use Twig\Loader\FilesystemLoader as TwigFilesystemLoader;
	use Twig\Environment as TwigEnvironment;
	use Twig\Extension\DebugExtension as TwigDebugExtension;
	use Twig\TwigFunction;
	use Twig\TwigFilter;

	class DisplayEngine {
		private $twig;
		private $directories = [];
		private $basepath;
		private $vars = [];
		private $pageID = '';
		private $customSidebar = FALSE;
		private $restrictedMode = FALSE;
		private $banners = [];

		public function __construct($siteconfig) {
			$config = $siteconfig['templates'];

			$loader = new TwigFilesystemLoader();
			$themes = [];
			if (isset($config['theme'])) {
				$themes = is_array($config['theme']) ? $config['theme'] : [$config['theme']];
			}
			foreach (array_unique(array_merge($themes, ['default'])) as $theme) {
				$path = $config['dir'] . '/' . $theme;
				if (file_exists($path)) {
					$loader->addPath($path, $theme);
					$loader->addPath($path, '__main__');
					$this->directories[] = $path;
				}
			}

			$twig = new TwigEnvironment($loader, array(
				'cache' => $config['cache'],
				'auto_reload' => true,
				'debug' => true,
				'autoescape' => 'html',
			));

			$twig->addExtension(new TwigDebugExtension());

			$this->basepath = dirname($_SERVER['SCRIPT_FILENAME']) . '/';
			$this->basepath = preg_replace('#^' . preg_quote($_SERVER['DOCUMENT_ROOT']) . '#', '/', $this->basepath);
			$this->basepath = preg_replace('#^/+#', '/', $this->basepath);

			$twig->addFunction(new TwigFunction('url', function ($path) { return $this->getURL($path); }));
			$twig->addFunction(new TwigFunction('apiurl', function ($path) use ($siteconfig) { return sprintf('%s/%s', rtrim($siteconfig['api_public'], '/'), ltrim($path, '/')); }));
			$twig->addFunction(new TwigFunction('getVar', function ($var) { return $this->getVar($var); }));
			$twig->addFunction(new TwigFunction('hasPermission', function($permissions) { return $this->hasPermission($permissions); }));

			$twig->addFunction(new TwigFunction('startsWith', function($haystack, $needle) { return startsWith($haystack, $needle); }));
			$twig->addFunction(new TwigFunction('endsWith', function($haystack, $needle) { return endsWith($haystack, $needle); }));
			$twig->addFunction(new TwigFunction('parseBool', function($input) { return parseBool($input); }));

			$twig->addFunction(new TwigFunction('shouldShowElevateButton', function() { return $this->shouldShowElevateButton(); }));
			$twig->addFunction(new TwigFunction('flash', function() { $this->displayFlash(); }));
			$twig->addFunction(new TwigFunction('showSidebar', function() { $this->showSidebar(); }));
			$twig->addFunction(new TwigFunction('showHeaderMenu', function() { $this->showHeaderMenu(); }));
			$twig->addFunction(new TwigFunction('getARPA', function($domain) { return getARPA($domain); }));
			$twig->addFunction(new TwigFunction('getThemeInformation', function() { return getThemeInformation(); }));

			$twig->addFilter(new TwigFilter('getARPA', function($domain) {
				return getARPA($domain);
			}));

			$twig->addFilter(new TwigFilter('gravatar', function($input, $size = 20, $default = '') {
				if ($input != 'none') { $input = md5(strtolower($input)); }

				if ($default == '') {
					if ($input == 'none') { $default = 'mp'; }
					else { $default = 'retro'; }
				}
				return '//www.gravatar.com/avatar/' . $input . '.jpg?s=' . $size . '&d=' . $default;
			}));

			$twig->addFilter(new TwigFilter('yesno', function($input) {
				return parseBool($input) ? "Yes" : "No";
			}));

			$twig->addFilter(new TwigFilter('date', function($input) {
				return date('r', $input);
			}));

			$twig->addFilter(new TwigFilter('audit_format', function($input) {
				// Wrap "quoted strings" in <code> tags, escaping their contents
				$formatted = preg_replace_callback('/"([^"]*)"/', function($m) {
					return '<code>' . htmlspecialchars($m[0], ENT_QUOTES, 'UTF-8') . '</code>';
				}, $input);
				// Escape everything outside the <code> tags
				$parts = preg_split('/(<code>.*?<\/code>)/s', $formatted, -1, PREG_SPLIT_DELIM_CAPTURE);
				$result = '';
				foreach ($parts as $part) {
					if (strpos($part, '<code>') === 0) {
						$result .= $part;
					} else {
						$result .= htmlspecialchars($part, ENT_QUOTES, 'UTF-8');
					}
				}
				return $result;
			}, ['is_safe' => ['html']]));

			$twig->addFilter(new TwigFilter('json_highlight', function($json) {
			return preg_replace_callback(
				'/"((?:[^"\\\\]|\\\\.)*)"\h*(:?)|\b(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)\b|\b(true|false|null)\b/',
				function($m) {
					if (!empty($m[4])) {
						return '<span class="json-bool">' . $m[4] . '</span>';
					} else if (isset($m[3]) && $m[3] !== '') {
						return '<span class="json-num">' . htmlspecialchars($m[3], ENT_QUOTES, 'UTF-8') . '</span>';
					} else if ($m[2] === ':') {
						return '<span class="json-key">"' . htmlspecialchars($m[1], ENT_QUOTES, 'UTF-8') . '"</span>:';
					} else {
						return '<span class="json-str">"' . htmlspecialchars($m[1], ENT_QUOTES, 'UTF-8') . '"</span>';
					}
				},
				$json
			);
		}, ['is_safe' => ['html']]));

		$twig->addFilter(new TwigFilter('getRFC6238QRCode', function($input) {
				$ga = new PHPGangsta_GoogleAuthenticator();
				$user = session::getCurrentUser();
				return $ga->getQRCodeGoogleUrl($this->getVar('sitename') . ' ' . $user['user']['email'], $input);
			}));

			$this->vars = ['sitename' => '', 'pagetitle' => ''];

			$this->twig = $twig;
		}

		public function getTwig() {
			return $this->twig;
		}

		public function setPageID($pageID) {
			$this->pageID = $pageID;
			return $this;
		}

		public function setSiteName($sitename) {
			$this->vars['sitename'] = $sitename;
			return $this;
		}

		public function setRestrictedMode($mode) {
			$this->restrictedMode = $mode;
			return $this;
		}

		public function getRestrictedMode() {
			return $this->restrictedMode;
		}

		public function setTitle($title) {
			$this->vars['pagetitle'] = $title;
			return $this;
		}

		public function setSidebar($vars) {
			$this->customSidebar = $vars;
			return $this;
		}

		public function setVar($var, $value) {
			$this->vars[$var] = $value;
			return $this;
		}

		public function getVar($var) {
			return array_key_exists($var, $this->vars) ? $this->vars[$var] : '';
		}

		public function getBasePath() {
			return rtrim($this->basepath, '/');
		}

		public function getURL($path) {
			$path = sprintf('%s/%s', $this->getBasePath(), ltrim($path, '/'));

			return $path;
		}

		public function hasPermission($permissions) {
			if (session::isLoggedIn()) {
				$user = session::getCurrentUser();

				if (!is_array($permissions)) { $permissions = [$permissions]; }

				foreach ($permissions as $permission) {
					if (!array_key_exists($permission, $user['access']) || !parseBool($user['access'][$permission])) {
						return false;
					}
				}
				return true;
			}

			return false;
		}


		public function shouldShowElevateButton() {
			if (!$this->getVar('adminElevationEnabled')) { return false; }
			if (!startsWith($this->pageID, '/admin') && !startsWith($this->pageID, '/system')) { return false; }

			$adminPermissions = ['manage_users', 'manage_domains', 'manage_articles', 'manage_blocks', 'system_stats', 'system_service_mgmt', 'system_job_mgmt', 'impersonate_users'];
			foreach ($adminPermissions as $perm) {
				if ($this->hasPermission([$perm])) { return true; }
			}

			return false;
		}

		public function setExtraVars() {
			$this->setVar('sitetheme', session::get('sitetheme'));
			$this->setVar('sitethemedata', session::get('sitethemedata'));

			if (session::isLoggedIn()) {
				$user = session::getCurrentUser();
				if (isset($user['user'])) {
					$this->setVar('user', $user['user']);
				}
				if (isset($user['domainkey'])) {
					$this->setVar('domainkey', $user['domainkey']);
				}
				$this->setVar('useraccess', $user['access']);
				$this->setVar('userdomains', session::get('domains'));

				$domains = session::get('domains');
				$labels = [];
				foreach ($domains as $d => $data) {
					if (isset($data['userdata']) && $data['userdata'] !== '') {
						$labels[strtolower($data['userdata'])] = $data['userdata'];
					}
				}
				sort($labels);
				$this->setVar('domainLabels', $labels);

				$this->setVar('csrftoken', session::get('csrftoken'));
			}
		}

		public function display($template) {
			$this->setExtraVars();

			$this->twig->display('header.tpl', $this->vars);
			$this->twig->display($template, $this->vars);
			$this->twig->display('footer.tpl', $this->vars);
		}

		public function displayRaw($template) {
			$this->setExtraVars();

			$postProcessor = static::getPostProcessor($template, $this->getFile($template));

			if ($postProcessor == FALSE) {
				$this->twig->display($template, $this->vars);
			} else {
				$template = $this->twig->load($template);
				$parsedTemplate = $template->render($this->vars);
				echo call_user_func_array($postProcessor, [$parsedTemplate]);
			}
		}

		public function getFile($file) {
			$file = str_replace('../', '', $file);

			foreach ($this->directories as $dir) {
				$path = $dir . '/' . $file;
				if (file_exists($path)) {
					return $path;
				}
			}

			return FALSE;
		}

		public function displayBanner($type, $title, $message) {
			if ($type == 'error') { $type = 'danger'; }

			$this->banners[] = ['type' => $type, 'title' => $title, 'message' => $message];
		}

		public function flash($type, $title, $message, $raw = false) {
			if ($type == 'error') { $type = 'danger'; }

			session::append('DisplayEngine::Flash', ['type' => $type, 'title' => $title, 'message' => $message, 'raw' => $raw]);
		}

		public function displayFlash() {
			if (session::exists('DisplayEngine::Flash')) {
				$messages = session::get('DisplayEngine::Flash');
				foreach ($messages as $flash) {
					$this->twig->display('flash_message.tpl', $flash);
				}
				session::remove('DisplayEngine::Flash');
			}

			foreach ($this->banners as $flash) {
				$this->twig->display('flash_message.tpl', $flash);
			}
		}

		public function showSidebar() {
			$vars = [];

			if (!$this->getRestrictedMode()) {

				if ($this->customSidebar !== FALSE) {
					$vars = $this->customSidebar;
				} else {
					$menu = [];
					$sections = [];

					if (session::exists('domains') && !startsWith($this->pageID, '/admin')) {
						$vars['title'] = 'Domains List';
						$vars['showsearch'] = true;

						$section = [];
						$section[] = ['title' => 'Extra'];
						$section[] = ['title' => 'My Domains', 'link' => $this->getURL('/domains'),];
						$section[] = ['title' => 'Find Records', 'action' => 'findRecords', 'link' => $this->getURL('/domains/findRecords'),];
						if ($this->hasPermission(['domains_create'])) {
							$section[] = ['title' => 'Add Domain', 'button' => 'primary', 'action' => 'addUserDomain', 'link' => $this->getURL('/domains/create'),];
						}
						$sidebarLayout = session::get('sidebar/layout');
						if ($sidebarLayout == 'labels') {
							$section[] = ['div' => '<div id="newLabelDropZone" class="label-drop-zone">Drop here to create new label...</div>', 'plain' => true];
						}
						$menu[] = $section;

						$labelNames = ['' => 'Unlabelled'];

						$domains = session::get('domains');
						foreach ($domains as $domain => $data) {
							$label = ($sidebarLayout == 'labels') ? $data['userdata'] : $data['access'];

							$item = array();
							$item['link'] = $this->getURL('/domain/' . $domain);
							if (session::get('domain/defaultpage') == 'records') {
								$item['link'] .= '/records';
							}
							$item['title'] = $domain;
							$item['active'] = ($this->pageID == '/domain/' . $domain);
							$verificationBadge = ['classes' => ['verificationstate', 'state-' . $data['verification']['state']],
							                      'value' => '?',
							                      'title' => 'Verification state: ' . $data['verification']['state'] . ' as of ' . date('r', $data['verification']['time']),
							                     ];
							if ($data['verification']['state'] == 'valid') {
								$verificationBadge['value'] = '✓';
							} else if ($data['verification']['state'] == 'invalid') {
								$verificationBadge['value'] = 'X';
							}

							$item['badges'] = [$verificationBadge];

							$lockSVG = '<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" fill="currentColor" viewBox="0 0 16 16"><path d="M8 1a2 2 0 0 1 2 2v4H6V3a2 2 0 0 1 2-2m3 6V3a3 3 0 0 0-6 0v4a2 2 0 0 0-2 2v5a2 2 0 0 0 2 2h6a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2"/></svg>';
							$unlockSVG = '<svg xmlns="http://www.w3.org/2000/svg" width="12" height="12" fill="currentColor" viewBox="0 0 16 16"><path d="M11 1a2 2 0 0 0-2 2v4a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2h5V3a3 3 0 0 1 6 0v4a.5.5 0 0 1-1 0V3a2 2 0 0 0-2-2"/></svg>';

							$dnssecState = isset($data['dnssec']['state']) ? $data['dnssec']['state'] : 'unknown';
							if ($dnssecState == 'signed' || $dnssecState == 'signed_extra_keys') {
								$item['badges'][] = ['classes' => ['dnssecstate', 'state-signed'],
								                     'value' => $lockSVG,
								                     'title' => 'DNSSEC: ' . $dnssecState,
								                    ];
							} else if ($dnssecState == 'broken_signature') {
								$item['badges'][] = ['classes' => ['dnssecstate', 'state-broken'],
								                     'value' => $unlockSVG,
								                     'title' => 'DNSSEC: broken signature',
								                    ];
							} else {
								$item['badges'][] = ['classes' => ['dnssecstate', 'state-none'],
								                     'value' => $lockSVG,
								                     'title' => 'DNSSEC: ' . $dnssecState,
								                    ];
							}

							$delegationState = isset($data['delegation']['state']) ? $data['delegation']['state'] : 'unknown';
							if ($delegationState == 'missing' || $delegationState == 'incomplete') {
								$item['badges'][] = ['classes' => ['delegationstate', 'state-' . $delegationState],
								                     'value' => 'NS',
								                     'title' => 'Delegation from parent domain: ' . $delegationState,
								                    ];
							}

							$dataValue = [$domain];

							$rdns = getARPA($domain);
							if ($rdns !== FALSE) {
								$dataValue[] = $rdns;
								$dataValue[] = 'rdns';

								$item['hover'] = 'RDNS: ' . $rdns;
							} else if (do_idn_to_ascii($domain) != $domain) {
								$dataValue[] = do_idn_to_ascii($domain);
								$item['hover'] = do_idn_to_ascii($domain);
							}

							$item['dataValue'] = implode(' ', $dataValue);
							$item['data'] = ['domain' => $domain];
							if ($sidebarLayout == 'labels') {
								$item['data']['draggable-type'] = 'domain';
							}

							if (!isset($labelNames[strtolower($label)])) { $labelNames[strtolower($label)] = $label; }
							$sections[strtolower($label)][] = $item;
						}

						if (session::get('sidebar/layout') == 'labels') {
							$labels = array_keys($sections);
							sort($labels);
							foreach ($labels as $label) {
								$header = ['title' => $labelNames[strtolower($label)]];
								$header['data'] = ['label-target' => $labelNames[strtolower($label)]];
								if ($label !== '') {
									$header['data']['editable-key'] = $labelNames[strtolower($label)];
									$header['data']['editable-type'] = 'label';
								}
								$menu[] = array_merge([$header], $sections[$label]);
							}
						} else {
							foreach (['owner', 'admin', 'write', 'read'] as $section) {
								if (array_key_exists($section, $sections)) {
									$menu[] = array_merge([['title' => 'Access level: ' . ucfirst($section)]], $sections[$section]);
								}
							}
						}
					}

					$vars['menu'] = $menu;
				}
			}

			$this->twig->display('sidebar_menu.tpl', $vars);
		}

		public function showHeaderMenu() {
			$menu = [];

			if (!$this->getRestrictedMode()) {
				if ($this->hasPermission(['manage_users'])) {
					$menu[] = ['link' => $this->getURL('/admin/users'), 'title' => 'Manage Users', 'active' => ($this->pageID == '/admin/users')];
				}
				if ($this->hasPermission(['manage_domains'])) {
					$menu[] = ['link' => $this->getURL('/admin/domains'), 'title' => 'Manage Domains', 'active' => ($this->pageID == '/admin/domains')];
				}
				if ($this->hasPermission(['manage_articles'])) {
					$menu[] = ['link' => $this->getURL('/admin/articles'), 'title' => 'Manage Articles', 'active' => ($this->pageID == '/admin/aticles')];
				}
				if ($this->hasPermission(['manage_blocks'])) {
					$menu[] = ['link' => $this->getURL('/admin/blockregexes'), 'title' => 'Manage Blocks', 'active' => ($this->pageID == '/admin/blockregexes')];
				}
				if ($this->hasPermission(['system_stats'])) {
					$menu[] = ['link' => $this->getURL('/admin/stats'), 'title' => 'System Statistics', 'active' => ($this->pageID == '/admin/stats')];
				}
				if ($this->hasPermission(['system_service_mgmt'])) {
					$menu[] = ['link' => $this->getURL('/system/services'), 'title' => 'System Services', 'active' => ($this->pageID == '/system/services')];
				}
				if ($this->hasPermission(['system_job_mgmt'])) {
					$menu[] = ['link' => $this->getURL('/system/jobs'), 'title' => 'Job Status', 'active' => ($this->pageID == '/system/jobs')];
				}
				if ($this->hasPermission(['system_audit_log'])) {
					$menu[] = ['link' => $this->getURL('/system/audit'), 'title' => 'Audit Log', 'active' => ($this->pageID == '/system/audit')];
				}

				if (count($menu) > 0) {
					$public = ['link' => $this->getURL('/'), 'title' => 'Public', 'active' => (!startsWith($this->pageID, '/admin'))];
					array_unshift($menu, $public);
				}
			}

			$this->twig->display('header_menu.tpl', ['menu' => $menu]);
		}

		public static function getPostProcessor($template, $file = '') {
			// TODO: This shouldn't really end up being used in production.
			$postProcessor['scss'] = function ($raw) use ($template, $file) {
				try {
					$compiler = new \ScssPhp\ScssPhp\Compiler();
					// $compiler->setOutputStyle(\ScssPhp\ScssPhp\OutputStyle::COMPRESSED);

					if ($file != '') {
						$compiler->setImportPaths(dirname($file));
						// Doesn't seem to work nicely :(
						// $compiler->setSourceMap(\ScssPhp\ScssPhp\Compiler::SOURCE_MAP_INLINE);
					}
					return $compiler->compileString($raw)->getCss();
				} catch (\Throwable $ex) {
					return $raw;
				}
			};

			$bits = explode('.', $template);
			$ext = strtolower(array_pop($bits));
			if (array_key_exists($ext, $postProcessor)) {
				return $postProcessor[$ext];
			} else {
				return FALSE;
			}
		}
	}
