<div class="container">
{% block contenttop %}{% endblock %}
<form class="form-signin small" method="post" action="{{ url('/login') }}">
  <h1 class="form-signin-heading">2FA Required</h1>

  {% if twofactor_push %}
    <div id="2fapush" class="alert alert-info">
      <span class="spinner-border spinner-border-sm" role="status" aria-hidden="true"></span>
      Waiting for 2FA Push...
    </div>
  {% endif %}

  <div id="2famanual"{% if not twofactor_code %} class="d-none"{% endif %}>
    <label for="input2FAKey" class="visually-hidden">2FA Code</label>
    <input type="text" name="2fakey" id="input2FAKey" class="form-control" placeholder="2FA Code" autofocus autocomplete="off">
  </div>

  <div class="form-check">
    <label class="form-check-label">
      <input type="checkbox" name="savedevice" id="savedevice" class="form-check-input"">
      Remember this device
    </label>
  </div>
  <input type="text" name="devicename" id="devicename" class="form-control d-none" placeholder="Device Name" value="{{devicename}}">

  {% if twofactor_code or twofactor_push %}
    <div class="d-grid mt-2 gap-2">
      <button class="btn btn-lg btn-primary" type="submit">Sign in</button>
    </div>
  {% endif %}

  {% if not twofactor_code and not twofactor_push and not twofactor_webauthn %}
    <div class="alert alert-danger mt-2">
      Your account needs 2FA to log in, but there was a problem getting what is needed to use your passkey. Please try again later.
    </div>
  {% endif %}

  {% if twofactor_webauthn %}
    <div id="2fanowebauthn" class="alert alert-warning mt-2 d-none">
      Your account has a passkey, but this browser can't use passkeys on this address.
    </div>
    <div id="2fawebauthn" class="d-grid mt-2 gap-2 d-none" data-options="{{ twofactor_webauthn.options | json_encode }}" data-remaining="{{ twofactor_webauthn.remaining }}">
      <button class="btn btn-lg btn-outline-primary" type="button">Use passkey</button>
      <input type="hidden" name="webauthn" value="">
    </div>
  {% endif %}
</form>
</div>

<script src="{{ url('/assets/2fa.js') }}"></script>
