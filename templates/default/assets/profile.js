$(function() {
	$('span[data-hiddenText]').click(function () {
		$(this).text($(this).attr('data-hiddenText'));
	});

	$('.copykey').click(function () {
		var btn = $(this);
		var text = '' + btn.data('key');
		var original = btn.html();

		function onSuccess() {
			btn.html('&#10003;');
			setTimeout(function () { btn.html(original); }, 1500);
		}

		if (navigator.clipboard && navigator.clipboard.writeText) {
			navigator.clipboard.writeText(text).then(onSuccess);
		} else {
			var textarea = document.createElement('textarea');
			textarea.value = text;
			textarea.style.position = 'fixed';
			textarea.style.opacity = '0';
			document.body.appendChild(textarea);
			textarea.select();
			document.execCommand('copy');
			document.body.removeChild(textarea);
			onSuccess();
		}
	});

	$('button[data-action="saveuser"]').click(function () {
		$('#profileinfo').submit();
	});

	$('button[data-action="edituser"]').click(function () {
		if ($(this).data('action') == "edituser") {
			setUserEditable();

			$(this).data('action', 'cancel');
			$(this).html('Cancel');
			$(this).removeClass('btn-primary');
			$(this).addClass('btn-warning');
		} else if ($(this).data('action') == "cancel") {
			cancelEditUser();

			$(this).data('action', 'edituser');
			$(this).html('Edit user details');
			$(this).addClass('btn-primary');
			$(this).removeClass('btn-warning');
		}

		return false;
	});

	$('button[data-action="saveuser"]').click(function () {
		$('#editprofile').submit();
	});

	$("#editprofile").validate({
		highlight: function(element) {
			$(element).addClass('is-invalid');
		},
		unhighlight: function(element) {
			$(element).removeClass('is-invalid');
		},
		errorClass: 'invalid-feedback',
		rules: {
			password: {
				minlength: 6,
			},
			confirmpassword: {
				equalTo: "#password",
			},
			email: {
				email: true
			}
		},
	});


	$('button[data-action="editkey"]').click(function () {
		var row = $(this).parent('td').parent('tr');
		var nextRow = row.next();
		var recordid = row.data('value');

		if ($(this).data('action') == "editkey") {
			setKeyEditable(row, recordid);
			setKeyEditable(nextRow, recordid);

			$(this).data('action', 'cancel');
			$(this).html('Cancel');
			$(this).removeClass('btn-success');
			$(this).addClass('btn-warning');
		} else if ($(this).data('action') == "cancel") {
			cancelEditKey(row);
			cancelEditKey(nextRow);

			$(this).data('action', 'editkey');
			$(this).html('Edit');
			$(this).addClass('btn-success');
			$(this).removeClass('btn-warning');
		}

		return false;
	});

	$('button[data-action="savekey"]').click(function () {
		var row = $(this).parent('td').parent('tr');
		var nextRow = row.next();
		var saveform = row.find('form.editform');

		$('input[type="text"]', row).each(function (index) {
			saveform.append('<input type="hidden" name="' + $(this).attr('name') + '" value="' + escapeHtml($(this).val()) + '">');
		});
		$('input[type="radio"]:checked', row).each(function (index) {
			saveform.append('<input type="hidden" name="' + $(this).attr('name') + '" value="' + escapeHtml($(this).val()) + '">');
		});

		$('input[type="text"]', nextRow).each(function (index) {
			saveform.append('<input type="hidden" name="' + $(this).attr('name') + '" value="' + escapeHtml($(this).val()) + '">');
		});

		// TODO: Do this with AJAX.
		saveform.submit();
	});

	$('button[data-action="deletekey"]').click(function () {
		var row = $(this).parent('td').parent('tr');
		var deleteform = row.find('form.deleteform');

		var okButton = $('#confirmDelete button[data-action="ok"]');
		okButton.removeClass("btn-success").addClass("btn-danger").text("Delete API Key");

		okButton.off('click').click(function () {
			// TODO: Do this with AJAX.
			deleteform.submit();
		});

		$('#confirmDelete').modal('show');
	});

	$('#showaddkey').click(function () {
		$('#addkeycard').removeClass('d-none');
		$(this).addClass('d-none');
	});

	$('#canceladdkey').click(function () {
		$('#addkeycard').addClass('d-none');
		$('#showaddkey').removeClass('d-none');
	});

	$("#addkeyform").validate({
		highlight: function(element) {
			$(element).addClass('is-invalid');
		},
		unhighlight: function(element) {
			$(element).removeClass('is-invalid');
		},
		errorClass: 'invalid-feedback',
		errorPlacement: function () { },
		rules: {
			description: {
				required: true
			}
		},
	});

	$('button[data-action="edit2fakey"]').click(function () {
		var row = $(this).parent('td').parent('tr');
		var recordid = row.data('value');

		if ($(this).data('action') == "edit2fakey") {
			set2FAKeyEditable(row, recordid);

			$(this).data('action', 'cancel');
			$(this).html('Cancel');
			$(this).removeClass('btn-success');
			$(this).addClass('btn-warning');
		} else if ($(this).data('action') == "cancel") {
			cancelEdit2FAKey(row);

			$(this).data('action', 'edit2fakey');
			$(this).html('Edit');
			$(this).addClass('btn-success');
			$(this).removeClass('btn-warning');
		}

		return false;
	});

	$('button[data-action="save2fakey"]').click(function () {
		var row = $(this).parent('td').parent('tr');
		var saveform = row.find('form.editform');

		$('input[type="text"]', row).each(function (index) {
			saveform.append('<input type="hidden" name="' + $(this).attr('name') + '" value="' + escapeHtml($(this).val()) + '">');
		});
		$('input[type="radio"]:checked', row).each(function (index) {
			saveform.append('<input type="hidden" name="' + $(this).attr('name') + '" value="' + escapeHtml($(this).val()) + '">');
		});

		// TODO: Do this with AJAX.
		saveform.submit();
	});

	$('button[data-action="delete2fakey"]').click(function () {
		var row = $(this).parent('td').parent('tr');
		var deleteform = row.find('form.deleteform');

		var okButton = $('#confirmDelete2FA button[data-action="ok"]');
		okButton.removeClass("btn-success").addClass("btn-danger").text("Delete 2FA Key");

		okButton.off('click').click(function () {
			// TODO: Do this with AJAX.
			deleteform.submit();
		});

		$('#confirmDelete2FA').modal('show');
	});

	$('#showadd2fa').click(function () {
		$('#add2facard').removeClass('d-none');
		$(this).addClass('d-none');
	});

	$('#canceladd2fa').click(function () {
		$('#add2facard').addClass('d-none');
		$('#showadd2fa').removeClass('d-none');
	});

	$('#add2faform select[name="type"]').change(setSecretVisibility);
	setSecretVisibility();

	function setSecretVisibility() {
		var selected = $('#add2faform select[name="type"]').find(':selected')[0];
		if (!selected) return;
		if (selected.hasAttribute('data-need')) {
			var need = selected.getAttribute('data-need');
			$('#add2faform [data-provide="' + need + '"]').show();

			$('#add2faform input[data-provide][data-provide!="' + need + '"]').val("");
			$('#add2faform [data-provide][data-provide!="' + need + '"]').hide();
		} else {
			$('#add2faform input[data-provide]').val("");
			$('#add2faform [data-provide]').hide();
		}
	};

	if (!WebAuthn.supported()) {
		$('#add2faform option[data-webauthn]').remove();
	}

	var reauth = $('#reauthwebauthn');
	if (reauth.length > 0 && WebAuthn.supported()) {
		reauth.find('button').click(function() {
			WebAuthn.getOrRefresh(reauth.data('options'), '{{ url('/webauthn/reauth.json') }}').then(function(result) {
				reauth.find('input[name="webauthn"]').val(result);
				reauth.closest('form')[0].submit();
			}).catch(function() {
				// Cancelled or failed, they can try again or use a password.
			});
		});

		reauth.removeClass('d-none');
	}

	$("#add2faform").validate({
		submitHandler: function(form) {
			var selected = $('#add2faform select[name="type"]').find(':selected')[0];
			if (selected.hasAttribute('data-webauthn')) {
				addWebAuthnKey($(form));
			} else {
				form.submit();
			}
		},
		highlight: function(element) {
			$(element).addClass('is-invalid');
		},
		unhighlight: function(element) {
			$(element).removeClass('is-invalid');
		},
		errorClass: 'invalid-feedback',
		errorPlacement: function () { },
		rules: {
			description: {
				required: true
			},
			secret: {
				required: function() {
					var e = $('#add2faform select[name="type"]').find(':selected')[0];
					return e.hasAttribute('data-need') && e.getAttribute('data-need') == 'secret';
				}
			},
			countrycode: {
				required: function() {
					var e = $('#add2faform select[name="type"]').find(':selected')[0];
					return e.hasAttribute('data-need') && e.getAttribute('data-need') == 'phone';
				}
			},
			phone: {
				required: function() {
					var e = $('#add2faform select[name="type"]').find(':selected')[0];
					return e.hasAttribute('data-need') && e.getAttribute('data-need') == 'phone';
				}
			}
		},
	});

	$('button[data-action="delete2fadevice"]').click(function () {
		var row = $(this).parent('td').parent('tr');
		var deleteform = row.find('form.deleteform');

		var okButton = $('#confirmDelete2FADevice button[data-action="ok"]');
		okButton.removeClass("btn-success").addClass("btn-danger").text("Delete Device");

		okButton.off('click').click(function () {
			// TODO: Do this with AJAX.
			deleteform.submit();
		});

		$('#confirmDelete2FADevice').modal('show');
	});
});

var optionsValues = {};

optionsValues['domain_defaultpage'] = {
  "details": "Domain Details",
  "records": "Domain Records"
};

optionsValues['sidebar_layout'] = {
  "access": "Access Level",
  "labels": "Label View"
};

{% set themeInfo = getThemeInformation() %}
optionsValues['sitetheme'] = {
	"__groupLabels": {{ themeInfo.groups|json_encode|raw }},
	{% for themeid, theme in themeInfo.themes %}
		{% if not theme.hidden|default(false) or sitetheme == themeid %}
			{% set label = (theme.hidden|default(false) ? '[HIDDEN] ' : '') ~ (theme.deprecated|default(false) ? '[DEPRECATED] ' : '') ~ theme.name ~ (theme.default|default(false) ? ' [Default]' : '') %}
			{% set groups = theme.groups|default('') %}
			{% if groups is not iterable %}{% set groups = [groups] %}{% endif %}
			"{{ themeid }}": {"label": "{{ label }}", "groups": {{ groups|json_encode|raw }}},
		{% endif %}
	{% endfor %}
};

optionsValues['avatar'] = {
  "gravatar": "Use Gravatar",
  "none": "No Avatar"
};

function setUserEditable() {
	$('#usercontrols a').addClass('d-none');
	$('#usercontrols button[data-action="saveuser"]').removeClass('d-none');

	$('table#profileinfo td[data-name]').each(function (index) {
		var field = $(this);
		var value = (field.data('edited-value') == undefined || field.data('edited-value') == null) ? field.data('value') : field.data('edited-value');
		var key = field.data('name');
		var fieldType = field.data('type') == undefined ? 'text' : field.data('type');

		if (field.data('rich') != undefined) {
			field.data('rich', field.html());
		}

		if (fieldType == 'option') {
			var options = optionsValues[key];
			var select = '<select class="form-control form-control-sm" name="' + key + '">';

			// Detect rich format (value is object with .label) vs simple (value is string)
			var isRich = false;
			$.each(options, function(k, v) { isRich = (typeof v === 'object'); return false; });

			if (isRich) {
				var groupLabels = options['__groupLabels'] || {};
				var groups = {};
				var groupOrder = [];
				$.each(options, function(optionkey, optiondata) {
					if (optionkey === '__groupLabels') return;
					$.each(optiondata.groups || [''], function(i, g) {
						if (!(g in groups)) { groups[g] = []; groupOrder.push(g); }
						groups[g].push('<option ' + (value == optionkey ? 'selected' : '') + ' value="' + optionkey + '">' + escapeHtml(optiondata.label) + '</option>');
					});
				});
				// Emit ungrouped options first
				if ('' in groups) {
					select += groups[''].join('');
				}
				$.each(groupOrder, function(i, g) {
					if (g === '') return;
					var displayLabel = groupLabels[g] || g;
					select += '<optgroup label="' + escapeHtml(displayLabel) + '">' + groups[g].join('') + '</optgroup>';
				});
			} else {
				$.each(options, function(optionkey, optionvalue) {
					select += '<option ' + (value == optionkey ? 'selected' : '') + ' value="' + optionkey + '">' + optionvalue + '</option>';
				});
			}

			select += '</select>';
			field.html(select);
		} else {
			field.html('<input type="' + fieldType + '" class="form-control form-control-sm" id="' + key + '" name="' + key + '" value="' + escapeHtml(value) + '">');
		}
	});
	$('table#profileinfo tr[data-hidden]').removeClass('d-none');

}

function cancelEditUser() {
	$('#usercontrols a').removeClass('d-none');
	$('#usercontrols button[data-action="saveuser"]').addClass('d-none');

	$('table#profileinfo td[data-name]').each(function (index) {
		var field = $(this);
		if (field.data('rich') != undefined) {
			field.html(field.data('rich'));
		} else {
			field.text(field.data('value'));
		}
		field.data('edited-value', null);
	});
	$('table#profileinfo tr[data-hidden]').addClass('d-none');
}

var newAPIKeyCount = 0;
function setKeyEditable(row, recordid) {
	row.find('button[data-action="deletekey"]').addClass('d-none');
	row.find('button[data-action="savekey"]').removeClass('d-none');

	var fieldName = 'key';
	if (recordid == undefined) {
		var fieldName = 'newkey';
		recordid = newAPIKeyCount++;
	}

	$('td[data-text]', row).each(function (index) {
		var field = $(this);
		var value = (field.data('edited-value') == undefined || field.data('edited-value') == null) ? field.data('value') : field.data('edited-value');
		var key = field.data('name');
		var fieldType = field.data('type') == undefined ? 'text' : field.data('type');

		field.html('<input type="' + fieldType + '" class="form-control form-control-sm" name="' + fieldName + '[' + recordid + '][' + key + ']" value="' + escapeHtml(value) + '">');
	});

	editableYesNo(row, fieldName, recordid);
}

function cancelEditKey(row) {
	row.find('button[data-action="deletekey"]').removeClass('d-none');
	row.find('button[data-action="savekey"]').addClass('d-none');

	$('td[data-radio]', row).each(function (index) {
		var field = $(this);

		if (field.data('value') == "Yes") {
			field.html('<span class="badge bg-success">' + escapeHtml(field.data('value')) + '</span>');
		} else {
			field.html('<span class="badge bg-danger">' + escapeHtml(field.data('value')) + '</span>');
		}
		field.data('edited-value', null);
	});

	$('td[data-text]', row).each(function (index) {
		var field = $(this);
		field.html(escapeHtml(field.data('value')));
		field.data('edited-value', null);
	});
}

function editableYesNo(row, fieldName, recordid) {
	$('td[data-radio]', row).each(function (index) {
		var field = $(this);
		var value = (field.data('edited-value') == undefined || field.data('edited-value') == null) ? field.data('value') : field.data('edited-value');
		var key = field.data('name');

		var radioButtons = '';
		radioButtons += '<div class="btn-group" data-bs-toggle="buttons">';
		radioButtons += '  <label class="btn btn-sm" data-active="btn-success" data-inactive="btn-outline-success" data-toggle-class>';
		radioButtons += '    <input type="radio" class="btn-check" name="' + fieldName + '[' + recordid + '][' + key + ']" value="true" autocomplete="off" ' + (value == "Yes" ? 'checked' : '') + '>Yes';
		radioButtons += '  </label>';
		radioButtons += '  <label class="btn btn-sm" data-active="btn-danger" data-inactive="btn-outline-danger" data-toggle-class>';
		radioButtons += '    <input type="radio" class="btn-check" name="' + fieldName + '[' + recordid + '][' + key + ']" value="false" autocomplete="off" ' + (value == "No" ? 'checked' : '') + '>No';
		radioButtons += '  </label>';
		radioButtons += '</div>';
		radioButtons = $(radioButtons);
		field.html(radioButtons);

		// Change state.
		$('input[type=radio]', radioButtons).change(function() {
			var container = $(this).parent('label').parent('div');

			$('label[data-toggle-class]', container).each(function() {
				if ($(this).find('input[type=radio]:checked').length == 0) {
					$(this).removeClass($(this).attr('data-active'));
					$(this).addClass($(this).attr('data-inactive'));
				} else {
					$(this).addClass($(this).attr('data-active'));
					$(this).removeClass($(this).attr('data-inactive'));
				}
			});
		});

		// Set initial state
		$('label[data-toggle-class]', radioButtons).each(function() {
			if ($(this).find('input[type=radio]:checked').length == 0) {
				$(this).removeClass($(this).attr('data-active'));
				$(this).addClass($(this).attr('data-inactive'));
			} else {
				$(this).addClass($(this).attr('data-active'));
				$(this).removeClass($(this).attr('data-inactive'));
			}
		});
	});
}

// Security keys and passkeys are added and then verified in one go, as the
// browser needs to talk to the key in between.
function addWebAuthnKey(form) {
	var csrftoken = form.find('input[name="csrftoken"]').val();
	var button = form.find('button[type="submit"]');
	var error = form.find('#add2faerror');
	button.prop('disabled', true);
	error.addClass('d-none');

	var failed = function(message, keyid) {
		button.prop('disabled', false);
		error.text(message).removeClass('d-none');

		if (keyid !== undefined) {
			// Don't leave the unverified key behind. If it did actually get
			// verified and we just didn't hear about it, this leaves it be.
			$.post(form.data('delete-url') + keyid + '.json', {csrftoken: csrftoken, pendingonly: 1});
		}
	};

	$.post(form.attr('action') + '.json', form.serialize()).done(function(data) {
		if (data['success'] === undefined || data['success'][1] === undefined) {
			failed(data['error'] !== undefined ? data['error'] : 'There was an error adding the key.');
			return;
		}

		var key = data['success'][1];
		WebAuthn.create(key['options']).then(function(credential) {
			$.post(form.data('verify-url') + key['id'] + '.json', {csrftoken: csrftoken, attestation: JSON.stringify(credential)}).done(function(data) {
				if (data['success'] !== undefined) {
					window.location.reload();
				} else {
					failed(data['error'] !== undefined ? data['error'] : 'There was an error verifying the key.', key['id']);
				}
			}).fail(function() {
				failed('There was an error verifying the key.', key['id']);
			});
		}).catch(function(e) {
			failed('The passkey was not added. ' + WebAuthn.describeError(e), key['id']);
		});
	}).fail(function() {
		failed('There was an error adding the key.');
	});
}

var new2FAKeyCount = 0;
function set2FAKeyEditable(row, recordid) {
	row.find('button[data-action="delete2fakey"]').addClass('d-none');
	row.find('button[data-action="save2fakey"]').removeClass('d-none');

	var fieldName = 'key';
	if (recordid == undefined) {
		var fieldName = 'newkey';
		recordid = newAPIKeyCount++;
	}

	$('td[data-text]', row).each(function (index) {
		var field = $(this);
		var value = (field.data('edited-value') == undefined || field.data('edited-value') == null) ? field.data('value') : field.data('edited-value');
		var key = field.data('name');
		var fieldType = field.data('type') == undefined ? 'text' : field.data('type');

		field.html('<input type="' + fieldType + '" class="form-control form-control-sm" name="' + fieldName + '[' + recordid + '][' + key + ']" value="' + escapeHtml(value) + '">');
	});
}

function cancelEdit2FAKey(row) {
	row.find('button[data-action="delete2fakey"]').removeClass('d-none');
	row.find('button[data-action="save2fakey"]').addClass('d-none');

	$('td[data-radio]', row).each(function (index) {
		var field = $(this);

		if (field.data('value') == "Yes") {
			field.html('<span class="badge bg-success">' + escapeHtml(field.data('value')) + '</span>');
		} else {
			field.html('<span class="badge bg-danger">' + escapeHtml(field.data('value')) + '</span>');
		}
		field.data('edited-value', null);
	});

	$('td[data-text]', row).each(function (index) {
		var field = $(this);
		field.html(escapeHtml(field.data('value')));
		field.data('edited-value', null);
	});
}
