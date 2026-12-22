{% set linkable = getSSOProviders() | filter(p => p.canlink) %}
{% if linkable is not empty and hasPermission(['user_write']) and not hasPermission(['prevent_sso_linking']) %}
<br><br>

<H2>Link Account</H2>

<p>Link your account so that you log in with one of these instead of a password.</p>

{% for provider in linkable %}
	<button type="button" class="btn btn-primary" data-bs-toggle="modal" data-bs-target="#linkSSO-{{ provider.id }}">Link to {{ provider.name }}</button>

	{% embed 'blocks/modal_confirm.tpl' with {'id': 'linkSSO-' ~ provider.id, 'provider': provider, 'csrftoken': csrftoken} only %}
		{% block title %}
			Link to {{ provider.name }}
		{% endblock %}

		{% block body %}
			<p>Once your account is linked, {{ provider.name }} will be the only way to log in to it:</p>
			<ul>
				<li>Your password will be removed.</li>
				<li>Any 2FA keys and passkeys that you have will stop working.</li>
				<li>Your email address will be changed to match {{ provider.name }}.</li>
				<li>Any API keys that you have will keep working.</li>
			</ul>
			<p>You can not undo this yourself.</p>
		{% endblock %}

		{% block buttons %}
			<button type="button" class="btn btn-primary" data-bs-dismiss="modal">Cancel</button>
			<form method="post" action="{{ url('/sso/' ~ provider.id ~ '/link') }}">
				<input type="hidden" name="csrftoken" value="{{csrftoken}}">
				<button type="submit" class="btn btn-danger">Link to {{ provider.name }}</button>
			</form>
		{% endblock %}
	{% endembed %}
{% endfor %}
{% endif %}
