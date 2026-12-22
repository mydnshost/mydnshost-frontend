<div class="container">
{% block contenttop %}{% endblock %}
<form class="form-signin small" method="post">
  <h1 class="form-signin-heading">Please sign in</h1>
  {% if localLoginEnabled() %}
  <label for="inputEmail" class="visually-hidden">Email address</label>
  <input type="email" name="user" id="inputEmail" class="form-control" placeholder="Email address" required autofocus>
  <label for="inputPassword" class="visually-hidden">Password</label>
  <input type="password" name="pass" id="inputPassword" class="form-control" placeholder="Password" required>

  <div class="d-grid">
    <button class="btn btn-lg btn-primary" type="submit">Sign in</button>
  </div>

  {% include 'blocks/passkey_login.tpl' %}
  {% endif %}
  {% include 'blocks/sso_login.tpl' %}

      {% if localLoginEnabled() %}
      <div class="float-start">
        <a href="{{ url('/forgotpassword') }}" class="">Forgot Password</a>
        {% if registerEnabled() %}
         -
        <a href="{{ url('/register') }}" class="">Register</a>
        {% endif %}
      </div>
      {% endif %}
</form>
</div>
