// Helpers for using security keys and passkeys.
//
// Options come from the API as JSON with binary values base64url encoded,
// and credentials go back the same way.
var WebAuthn = (function() {
	function toBuffer(value) {
		var data = atob(value.replace(/-/g, '+').replace(/_/g, '/'));
		var buffer = new Uint8Array(data.length);
		for (var i = 0; i < data.length; i++) { buffer[i] = data.charCodeAt(i); }
		return buffer.buffer;
	}

	function fromBuffer(buffer) {
		var bytes = new Uint8Array(buffer);
		var data = '';
		for (var i = 0; i < bytes.length; i++) { data += String.fromCharCode(bytes[i]); }
		return btoa(data).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
	}

	function descriptors(list) {
		return (list || []).map(function(c) { return $.extend({}, c, {id: toBuffer(c.id)}); });
	}

	function parseCreationOptions(options) {
		if (PublicKeyCredential.parseCreationOptionsFromJSON) {
			return PublicKeyCredential.parseCreationOptionsFromJSON(options);
		}

		return $.extend({}, options, {
			challenge: toBuffer(options.challenge),
			user: $.extend({}, options.user, {id: toBuffer(options.user.id)}),
			excludeCredentials: descriptors(options.excludeCredentials)
		});
	}

	function parseRequestOptions(options) {
		if (PublicKeyCredential.parseRequestOptionsFromJSON) {
			return PublicKeyCredential.parseRequestOptionsFromJSON(options);
		}

		return $.extend({}, options, {
			challenge: toBuffer(options.challenge),
			allowCredentials: descriptors(options.allowCredentials)
		});
	}

	function toJSON(credential) {
		// Credentials from password manager extensions aren't always real
		// ones, and the native method refuses to work on them.
		try {
			if (credential.toJSON) { return credential.toJSON(); }
		} catch (e) { }

		var response = {clientDataJSON: fromBuffer(credential.response.clientDataJSON)};
		if (credential.response.attestationObject) {
			response.attestationObject = fromBuffer(credential.response.attestationObject);
			response.transports = credential.response.getTransports ? credential.response.getTransports() : [];
		} else {
			response.authenticatorData = fromBuffer(credential.response.authenticatorData);
			response.signature = fromBuffer(credential.response.signature);
			if (credential.response.userHandle) { response.userHandle = fromBuffer(credential.response.userHandle); }
		}

		return {
			id: credential.id,
			rawId: fromBuffer(credential.rawId),
			type: credential.type,
			response: response,
			clientExtensionResults: credential.getClientExtensionResults()
		};
	}

	// When the page (and any challenges that came with it) was loaded.
	var loaded = Date.now();

	return {
		// Can this browser do any of this?
		supported: function() {
			return window.PublicKeyCredential !== undefined && navigator.credentials !== undefined;
		},

		// Something a person can read for when create or get fails. Browsers
		// deliberately don't say if it was cancelled, timed out or refused.
		describeError: function(e) {
			switch (e && e.name) {
				case 'NotAllowedError':
					return 'The request was cancelled or timed out.';
				case 'InvalidStateError':
					return 'This passkey has already been added to your account.';
				case 'SecurityError':
					return 'Passkeys can not be used on this address.';
				case 'NotSupportedError':
					return 'This device or passkey provider is not able to create this type of passkey.';
				default:
					return 'There was a problem talking to the passkey.';
			}
		},

		// Register a new credential, resolves to the credential as JSON.
		create: function(options) {
			return navigator.credentials.create({publicKey: parseCreationOptions(options)}).then(toJSON);
		},

		// Use an existing credential to answer a challenge. Resolves to the
		// answer to send back, as a JSON string.
		get: function(options) {
			return navigator.credentials.get({publicKey: parseRequestOptions(options)}).then(function(credential) {
				return JSON.stringify({challengeId: options.challengeId, credential: toJSON(credential)});
			});
		},

		// As get(), for a challenge that came with the page. Challenges only
		// last 5 minutes, so if the page has been open for too long then a
		// new one is fetched from the given url first.
		getOrRefresh: function(options, url) {
			if (Date.now() - loaded < 270000) { return this.get(options); }

			var self = this;
			return new Promise(function(resolve, reject) {
				$.getJSON(url).done(function(data) {
					if (data['options'] === undefined) {
						reject(new Error('Unable to get challenge.'));
					} else {
						resolve(self.get(data['options']));
					}
				}).fail(reject);
			});
		}
	};
})();
