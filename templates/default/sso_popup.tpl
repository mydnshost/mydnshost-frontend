<!DOCTYPE html>
<html lang="en">
	<head>
		<meta charset="utf-8">
		<meta name="viewport" content="width=device-width, initial-scale=1">
		<title>{{ sitename }}</title>
		<style>
			:root { color-scheme: light dark; }
			body { font-family: sans-serif; margin: 3em; text-align: center; }
		</style>
	</head>
	<body>
		{% if error is defined %}
			<p><strong>{{ error }}</strong></p>
		{% else %}
			<p>Admin elevation successful.</p>
		{% endif %}
		<p>You can close this window.</p>

		{% if error is not defined %}
			<script>
				// The page that opened us is waiting to hear about this. We can't
				// tell it directly, as having been to another site can lose our
				// link to it.
				if (typeof BroadcastChannel !== 'undefined') {
					new BroadcastChannel('admin_elevation').postMessage({ type: 'elevated', expires: {{ expires }} });
				}
				window.close();
			</script>
		{% endif %}
	</body>
</html>
