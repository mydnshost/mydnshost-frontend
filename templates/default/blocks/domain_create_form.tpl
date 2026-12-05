<div class="form-group row mb-3">
	<label for="domainname" class="col-4 col-form-label">Domain Name</label>
	<div class="col-8">
		<input class="form-control" type="text" value="" id="domainname" name="domainname">
	</div>
</div>
<div class="form-group row mb-3">
	<div class="col-8 offset-4">
		<div class="form-check">
			<input type="hidden" value="false" name="delegate">
			<input class="form-check-input" type="checkbox" value="true" id="delegate" name="delegate" checked>
			<label class="form-check-label" for="delegate">Delegate from parent domain</label>
			<small class="form-text text-muted d-block">If this is a subdomain of a domain we also host, add NS and DS records for it to that domain.</small>
		</div>
	</div>
</div>
{% if hasPermission(['manage_domains']) %}
	<div class="form-group row mb-3{% if hide_owner %} d-none{% endif %}" id="domainOwnerRow">
		<label for="owner" class="col-4 col-form-label">Owner</label>
		<div class="col-8">
			<input class="form-control" type="text" value="" id="owner" name="owner">
		</div>
	</div>
{% endif %}
