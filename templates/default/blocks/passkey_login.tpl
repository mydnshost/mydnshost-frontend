{# Button for logging in with just a passkey, for use inside a login form. #}
{% if canLoginWithPasskey() %}
  <div class="passkeylogin d-grid mt-2 gap-2 d-none">
    <button class="btn btn-lg btn-outline-primary" type="button">Sign in with passkey</button>
  </div>

  <script>
  $(function() {
    if (!WebAuthn.supported()) return;

    $('.passkeylogin').removeClass('d-none').find('button').click(function() {
      $.ajax({
        url: '{{ url('/login/passkey.json') }}',
      }).done(function(data) {
        if (data['options'] === undefined) return;

        WebAuthn.get(data['options']).then(function(result) {
          // We're inside the password form, so this needs its own.
          var form = $('<form method="post" class="d-none">').attr('action', '{{ url('/login') }}');
          form.append($('<input type="hidden" name="passkey">').val(result));
          form.appendTo('body').submit();
        }).catch(function() {
          // Cancelled or failed, they can try again or use a password.
        });
      });
    });
  });
  </script>
{% endif %}
