<?php
	// Database Details

	$config['templates']['dir'] = getEnvOrDefault('TEMPLATE_DIR', __DIR__ . '/templates');
	$config['templates']['theme'] = getEnvOrDefault('TEMPLATE_THEME', 'default');
	$config['templates']['cache'] = getEnvOrDefault('TEMPLATE_CACHE', __DIR__ . '/templates_c');

	$config['api'] = getEnvOrDefault('API_URL', 'https://api.mydnshost.co.uk/');
	$config['api_public'] = getEnvOrDefault('API_PUBLICURL', $config['api']);

	$config['sitename'] = getEnvOrDefault('SITE_NAME', 'MyDNSHost');

	// Hide the bits of the default theme that advertise the MyDNSHost service
	// (tagline and feature list on the home page, project link in the footer)
	// for instances that aren't a public service.
	$config['hideMarketing'] = getEnvOrDefault('HIDE_MARKETING', 'false');

	// Config for redis, used for storing sessions.
	$config['redis'] = getEnvOrDefault('REDIS_HOST', '');
	$config['redisPort'] = getEnvOrDefault('REDIS_PORT', 6379);
	$config['redisSessionPrefix'] = getEnvOrDefault('REDIS_SESSION_PREFIX', 'MyDNSHost-Web-Session');

	$config['securecookies'] = getEnvOrDefault('SECURE_COOKIES', false);

	$config['recaptcha']['site'] = getEnvOrDefault('RECAPTCHA_SITE', '');
	$config['recaptcha']['secret'] = getEnvOrDefault('RECAPTCHA_SECRET', '');

	$config['register']['termsText'] = getEnvOrDefault('TERMS_TEXT', 'I agree to the terms of service.');

	if (file_exists(dirname(__FILE__) . '/config.local.php')) {
		include(dirname(__FILE__) . '/config.local.php');
	}
