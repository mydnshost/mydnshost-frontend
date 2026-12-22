{# Buttons for logging in with an SSO provider. #}
{% for provider in getSSOProviders() %}
  <div class="ssologin d-grid mt-2 gap-2">
    <a class="btn btn-lg {{ localLoginEnabled() ? 'btn-outline-primary' : 'btn-primary' }}" href="{{ url('/sso/' ~ provider.id ~ '/login') }}">Sign in with {{ provider.name }}</a>
  </div>
{% endfor %}
