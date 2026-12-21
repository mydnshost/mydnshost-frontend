$(function() {
	$("#savedevice").change(function() {
		if (this.checked) {
			$("#devicename").removeClass('d-none');
		} else {
			$("#devicename").addClass('d-none');
		}
	});

	var webauthn = $('#2fawebauthn');
	if (webauthn.length > 0 && WebAuthn.supported()) {
		var webauthnOptions = webauthn.data('options');
		var webauthnExpires = Date.now() + (webauthn.data('remaining') * 1000);

		var useWebAuthn = function() {
			WebAuthn.get(webauthnOptions).then(function(result) {
				webauthn.find('input[name="webauthn"]').val(result);
				webauthn.closest('form').submit();
			}).catch(function() {
				// Cancelled or failed, they can try again or use a code.
			});
		};

		webauthn.find('button').click(function() {
			if (Date.now() < webauthnExpires) {
				useWebAuthn();
				return;
			}

			// The challenge we were given has expired, get a new one.
			$.ajax({
			  url: '{{ url('/2fa_webauthn.json') }}',
			}).done(function(data) {
				if (data['options'] !== undefined) {
					webauthnOptions = data['options'];
					webauthnExpires = Date.now() + 270000;
					useWebAuthn();
				}
			});
		});

		webauthn.removeClass('d-none');

		// Ask straight away, they can cancel it to use a code instead.
		if (Date.now() < webauthnExpires) {
			useWebAuthn();
		}
	}

	if (webauthn.length > 0 && !WebAuthn.supported()) {
		$('#2fanowebauthn').removeClass('d-none');
	}

	if ($('#2fapush').length > 0) {
		$.ajax({
		  url: '{{ url('/2fa_push.json') }}',
		}).done(function(data) {
			if (data['pushcode'] !== undefined) {
				$('#2fapush').html('2FA push approved!');
				$('#2fapush').removeClass('alert-info').addClass('alert-success');
				$('#input2FAKey').val(data['pushcode']);
				$('#2famanual').hide();
				// TODO: Auto-submit?
				// $('#2fapush').closest('form').submit();
			} else {
				$('#2fapush').html('2FA Push failed<br>Please enter a code manually.');
				$('#2fapush').removeClass('alert-info').addClass('alert-warning');
			}
		}).fail(function(data) {
		  $('#2fapush').html('2FA Push failed<br>Please enter a code manually.');
		  $('#2fapush').removeClass('alert-info').addClass('alert-warning');
		});
	}
});
