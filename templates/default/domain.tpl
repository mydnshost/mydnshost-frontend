<H1>
	Domain :: {{ domain.domain }}
	{% if subtitle %}<small class="subtitle">({{ subtitle }})</small>{% endif %}
</H1>

{% if domain.delegation and domain.delegation.state != 'ok' %}
{% set parentDomain = domain.delegation.parent %}
<div class="alert {% if domain.delegation.state == 'missing' %}alert-danger{% else %}alert-warning{% endif %}" role="alert">
	<h4 class="alert-heading">Delegation from {{ parentDomain }}</h4>
	<p>
		{{ parentDomain }} is also hosted here, but does not properly delegate to this domain. Most lookups will still work, as the same nameservers answer for both domains, but anything that follows the delegation (including DNSSEC validation) may not.
	</p>
	<ul>
		{% if domain.delegation.ns == 'missing' %}
			<li>{{ parentDomain }} has no NS records for this domain.</li>
		{% elseif domain.delegation.ns == 'mismatch' %}
			<li>The NS records for this domain in {{ parentDomain }} do not match the NS records in this domain.</li>
		{% endif %}
		{% if domain.delegation.ds == 'missing' %}
			<li>{{ parentDomain }} is signed with DNSSEC, but has no DS records for this domain.</li>
		{% elseif domain.delegation.ds == 'mismatch' %}
			<li>The DS records for this domain in {{ parentDomain }} do not match the keys for this domain.</li>
		{% endif %}
		{% if domain.delegation.glue in ['missing', 'mismatch'] %}
			<li>This domain uses nameservers within itself, which need glue records in {{ parentDomain }} that are missing or out of date.</li>
		{% endif %}
	</ul>
	{% if domain.delegation.canFix %}
	<form method="post" action="{{ url("#{pathprepend}/domain/#{domain.domain}/delegation") }}">
		<input type="hidden" name="csrftoken" value="{{csrftoken}}">
		<input type="hidden" name="ns" value="true">
		<p>
			This can be fixed by adding a record to {{ parentDomain }} that keeps its records for this domain in sync with this domain automatically.
		</p>
		{% if domain.delegation.parentSigned %}
			<div class="form-check">
				<input class="form-check-input" type="checkbox" name="ds" value="true" id="delegationDS" checked>
				<label class="form-check-label" for="delegationDS">Include DS records, so that this domain can be validated with DNSSEC.</label>
			</div>
		{% endif %}
		{% if domain.delegation.conflicts %}
			<p class="mt-2 mb-1">
				{{ parentDomain }} already has these records at or below this domain, which will need to be deleted:
			</p>
			<ul class="mono">
				{% for r in domain.delegation.conflicts %}
					<li>{{ r.name }} {{ r.type }} {{ r.content }}{% if r.disabled %} (disabled){% endif %}</li>
				{% endfor %}
			</ul>
			<div class="form-check">
				<input class="form-check-input" type="checkbox" name="deleteExisting" value="true" id="delegationDeleteExisting">
				<label class="form-check-label" for="delegationDeleteExisting">Delete these records from {{ parentDomain }}.</label>
			</div>
		{% endif %}
		<button type="submit" class="btn btn-sm btn-primary mt-2" data-needs-elevation>Fix delegation</button>
	</form>
	{% endif %}
</div>
{% endif %}

<form method="post" id="editsoaform">
<input type="hidden" name="csrftoken" value="{{csrftoken}}">
<input type="hidden" name="changetype" value="soa">
<table id="soainfo" class="table table-striped table-bordered">
	<tbody>
		<tr>
			<th>User-Specific Label</th>
			<td class="mono" data-name="custom_label" data-editable data-type="option" data-include-current data-value="{{ domain.userdata["uk.co.mydnshost.www/domain/label"] }}">{{ domain.userdata["uk.co.mydnshost.www/domain/label"] }}</td>
		</tr>
		<tr>
			<th>User-Specific Notes</th>
			<td class="mono pre" data-name="custom_notes" data-editable data-type="textarea" data-rich data-value="{{ domain.userdata["uk.co.mydnshost.www/domain/notes"] }}">{{ domain.userdata["uk.co.mydnshost.www/domain/notes"] }}</td>
		</tr>
		{% if domain.SOA %}
			<tr>
				<th>Primary Nameserver</th>
				<td class="mono" data-name="primaryNS" {% if has_domain_write %}data-editable{% endif %} data-soa data-value="{{ domain.SOA.primaryNS }}">{{ domain.SOA.primaryNS }}</td>
			</tr>
			<tr>
				<th>Admin Email Address</th>
				<td class="mono" data-name="adminAddress" {% if has_domain_write %}data-editable{% endif %} data-soa data-value="{{ domain.SOA.adminAddress }}">{{ domain.SOA.adminAddress }}</td>
			</tr>
			<tr>
				<th>Serial Number</th>
				<td class="mono" data-name="serial" {% if has_domain_write %}data-editable{% endif %} data-soa data-value="{{ domain.SOA.serial }}">{{ domain.SOA.serial }}</td>
			</tr>
			<tr>
				<th>Refresh Time</th>
				<td class="mono" data-name="refresh" {% if has_domain_write %}data-editable{% endif %} data-soa data-value="{{ domain.SOA.refresh }}">{{ domain.SOA.refresh }}</td>
			</tr>
			<tr>
				<th>Retry Time</th>
				<td class="mono" data-name="retry" {% if has_domain_write %}data-editable{% endif %} data-soa data-value="{{ domain.SOA.retry }}">{{ domain.SOA.retry }}</td>
			</tr>
			<tr>
				<th>Expire Time</th>
				<td class="mono" data-name="expire" {% if has_domain_write %}data-editable{% endif %} data-soa data-value="{{ domain.SOA.expire }}">{{ domain.SOA.expire }}</td>
			</tr>
			<tr>
				<th>Negative TTL</th>
				<td class="mono" data-name="minttl" {% if has_domain_write %}data-editable{% endif %} data-soa data-value="{{ domain.SOA.minttl }}">{{ domain.SOA.minttl }}</td>
			</tr>
		{% endif %}
		{% if not domain.aliasof %}
			<tr>
				<th>Default TTL for new records</th>
				<td class="mono" data-name="defaultttl" {% if has_domain_write %}data-editable{% endif %} data-value="{{ domain.defaultttl }}">{{ domain.defaultttl }}</td>
			</tr>
		{% endif %}
		<tr>
			<th>Disabled</th>
			<td class="state" data-radio="disabled" {% if has_domain_write %}data-editable{% endif %} data-value="{{ domain.disabled | yesno }}">
			{% if domain.disabled == 'true' %}
				<span class="badge bg-danger">
					Yes
				</span>
			{% else %}
				<span class="badge bg-success">
					No
				</span>
			{% endif %}
			</td>
		</tr>
		{% if has_domain_owner or domain.aliasof %}
			<tr>
				<th>Alias of</th>
				<td class="mono" data-rich data-type="option" data-include-current data-name="aliasof" {% if has_domain_write %}data-editable{% endif %} data-value="{{ domain.aliasof }}">
					{% if domain.aliasof %}
						<a href="{{ url("#{pathprepend}/domain/#{domain.aliasof}") }}">{{ domain.aliasof }}</a>
						{% if domain.superalias %}
							(=> <a href="{{ url("#{pathprepend}/domain/#{domain.superalias}") }}">{{ domain.superalias }}</a>)
						{% endif %}
					{% else %}
						None
					{% endif %}
				</td>
			</tr>
		{% endif %}
		{% if domain.aliases.direct %}
			<tr>
				<th>Direct Aliases</th>
				<td class="mono">
					{% for aliasname in domain.aliases.direct %}
						<a href="{{ url("#{pathprepend}/domain/#{aliasname}") }}">{{ aliasname }}</a><br>
					{% endfor %}
				</td>
			</tr>
		{% endif %}
		{% if domain.aliases.indirect %}
			<tr>
				<th>Indirect Aliases</th>
				<td class="mono">
					{% for aliasname in domain.aliases.indirect %}
						<a href="{{ url("#{pathprepend}/domain/#{aliasname}") }}">{{ aliasname }}</a><br>
					{% endfor %}
				</td>
			</tr>
		{% endif %}
		<tr>
			<th>Access level</th>
			<td id="myaccess" class="mono" data-myaccess="{{ domain_access_level }}">{{ domain_access_level | capitalize }}</td>
		</tr>
		<tr>
			<th>DNSSEC Keys</th>
			{% if domain.DNSSEC.DS %}
				<td>
					<span class="mono">{{ domain.DNSSEC.DS | join("\n") | nl2br }}</span>

					<br><br>
					<button type="button" data-action="dnssec-more" class="btn btn-primary btn-sm" role="button">More..</button>
					<div id="dnssec-more" class="d-none">
						{# {% for rrtype,rrdata in domain.DNSSEC %}
							{% if rrtype != 'DS' and rrtype != 'parsed' %}
								<br><br>
								<span class="mono">{{ rrdata | join("\n") | nl2br }}</span>
							{% endif %}
						{% endfor %} #}

						{% for keyid,keydata in domain.DNSSEC.parsed %}
							<br><br>
							<h4>Key ID: {{ keyid }}</h4>
							<table class="dnssec-parsed">
								{% for dstype,dsdata in keydata %}
									<tr>
										<th>
											{% if dstype == "Key ID" %}ID / Tag{% else %}{{ dstype }}{% endif %}
											{% if dstype == "Public Key" %}
												<button type="button" class="btn btn-sm btn-outline-secondary ms-1 copykey" data-key="{{ dsdata | replace({"\n": ""}) }}" title="Copy to clipboard">&#128203;</button>
											{% endif %}
										</th>
										{% if dstype == "Public Key" %}
											<td class="mono"><div style="user-select: all; word-break: break-all; max-width: 500px;">{{ dsdata | replace({"\n": ""}) }}</div></td>
										{% elseif (dstype matches '/^Digest \\d+$/') or dstype == "Key ID" %}
											<td class="mono" style="user-select: all;">{{ dsdata | nl2br }}</td>
										{% else %}
											<td class="mono">{{ dsdata | nl2br }}</td>
										{% endif %}
									</tr>
								{% endfor %}
							</table>
						{% endfor %}
					</div>
				</td>
			{% else %}
				<td>
					<em>Keys have not yet been generated. Keys will be generated when the zone is next reloaded.</em>
				</td>
			{% endif %}
		</tr>
		<tr>
			<th>Verification State</th>
			<td>
				<span class="badge verificationstate state-{{ domain.verificationstate }}" title="Verification state: {{ domain.verificationstate }} as of {{ domain.verificationstatetime | date }}">
					{%- if domain.verificationstate == 'valid' -%}
						✓
					{%- elseif domain.verificationstate == 'invalid' -%}
						X
					{%- else -%}
						?
					{%- endif -%}
				</span>
				{{ domain.verificationstate }} as of {{ domain.verificationstatetime | date }}

				{% if hasPermission(['domains_verify']) %}
					<a href="{{ url("#{pathprepend}/domain/#{domain.domain}/verify") }}" class="btn btn-info btn-sm" role="button">Update</a>
				{% endif %}
			</td>
		</tr>
		<tr>
			<th>DNSSEC State</th>
			<td>
				{% if domain.dnssecstate == 'signed' %}
					<span class="badge bg-success">Signed</span>
				{% elseif domain.dnssecstate == 'signed_extra_keys' %}
					<span class="badge bg-warning">Signed (Extra Keys)</span>
				{% elseif domain.dnssecstate == 'broken_signature' %}
					<span class="badge bg-danger">Broken Signature</span>
				{% elseif domain.dnssecstate == 'not_signed' %}
					<span class="badge bg-secondary">Not Signed</span>
				{% elseif domain.dnssecstate == 'not_verified' %}
					<span class="badge bg-secondary">Not Verified</span>
				{% else %}
					<span class="badge bg-secondary">Unknown</span>
				{% endif %}
			</td>
		</tr>
		{% if domain.delegation %}
			<tr>
				<th>Delegation</th>
				<td>
					{% if domain.delegation.state == 'ok' %}
						<span class="badge bg-success">OK</span>
					{% elseif domain.delegation.state == 'incomplete' %}
						<span class="badge bg-warning">Incomplete</span>
					{% else %}
						<span class="badge bg-danger">Missing</span>
					{% endif %}
					from {{ domain.delegation.parent }}
					{% if domain.delegation.managed %}
						(kept in sync automatically{% if 'DS' in domain.delegation.managed %}, including DS records{% endif %})
					{% endif %}
				</td>
			</tr>
		{% endif %}
	</tbody>
</table>
</form>

<div class="row" id="domaincontrols">
	<div class="col">
		{% if not domain.aliasof %}
			<a href="{{ url("#{pathprepend}/domain/#{domain.domain}/records") }}" class="btn btn-primary" role="button">View/Edit Records</a>
		{% endif %}

		<button type="button" data-action="editsoa" class="btn btn-primary" role="button" data-needs-elevation>Edit Domain Info</button>
		<button type="button" data-action="savesoa" class="btn btn-success d-none" role="button" data-needs-elevation>Save</button>

		<a href="{{ url("#{pathprepend}/domain/#{domain.domain}/export") }}" class="btn btn-primary" role="button">Export Zone</a>

		{% if hasPermission(['domains_stats']) %}
			<a href="{{ url("#{pathprepend}/domain/#{domain.domain}/stats") }}" class="btn btn-primary" role="button">Stats</a>
		{% endif %}
		{% if hasPermission(['domains_logs']) %}
			<a href="{{ url("#{pathprepend}/domain/#{domain.domain}/logs") }}" class="btn btn-primary" role="button">Logs</a>
		{% endif %}
		{% if hasPermission(['system_job_mgmt']) %}
			<a href="{{ url("#{pathprepend}/system/jobs?filter[data][domain]=#{domain.domain}") }}" class="btn btn-primary" role="button">Jobs</a>
		{% endif %}
		{% if hasPermission(['system_audit_log']) %}
			<a href="{{ url("#{pathprepend}/system/audit?filter[search]=#{domain.domain}") }}" class="btn btn-primary" role="button">Audit Log</a>
		{% endif %}
		<div class="float-end">
			{% if has_domain_write %}
				<a href="{{ url("#{pathprepend}/domain/#{domain.domain}/sync") }}" class="btn btn-info" role="button" data-needs-elevation>Resync Zone</a>
				{% if not domain.aliasof %}
					<a href="{{ url("#{pathprepend}/domain/#{domain.domain}/import") }}" class="btn btn-danger" role="button" data-needs-elevation>Import Zone</a>
				{% endif %}
			{% endif %}
			{% if has_domain_owner %}
				<button type="button" class="btn btn-danger" role="button" data-bs-toggle="modal" data-bs-target="#deleteModal" data-needs-elevation>Delete Domain</button>
			{% endif %}
		</div>


		{% if has_domain_owner %}
			{% embed 'blocks/modal_confirm.tpl' with {'id': 'deleteModal'} %}
				{% block title %}
					Delete Domain
				{% endblock %}

				{% block body %}
					Are you sure you want to delete this domain?
					<br><br>
					This will delete all records and data associated with this domain and can not be undone.
				{% endblock %}

				{% block buttons %}
					<button type="button" class="btn btn-primary" data-bs-dismiss="modal">Cancel</button>
					<form id="deletedomainform" method="post" action="{{ url("#{pathprepend}/domain/#{domain.domain}/delete") }}">
						<input type="hidden" name="csrftoken" value="{{csrftoken}}">
						<input type="hidden" name="confirm" value="true">
						<button type="submit" class="btn btn-danger">Delete domain</button>
					</form>
				{% endblock %}
			{% endembed %}
		{% endif %}
	</div>
</div>

<br><br>

<H2>Domain Access</H2>

<p>Control which users have access to view/edit this domain.</p>

<form method="post" id="editaccess">
<input type="hidden" name="csrftoken" value="{{csrftoken}}">
<input type="hidden" name="changetype" value="access">
<table id="accessinfo" class="table table-striped table-bordered">
	<thead>
		<tr>
			<th>Who</th>
			<th>Access Level</th>
			{% if has_domain_admin %}
				<th>Actions</th>
			{% endif %}
		</tr>
	</thead>
	<tbody>
		{% for email,access in domainaccess %}
		<tr {% if editedaccess[email] %} data-edited="true"{% endif %} {% if email == user.email %} data-self {% endif %}>
			<td class="who" data-value="{{ email }}">
				{% if userinfo[email].avatar == 'gravatar' %}
					<img src="{{ email | gravatar }}" alt="{{ email }}" class="avatar miniavatar" />&nbsp;
				{% elseif userinfo[email].avatar == 'none' %}
					<img src="{{ 'none' | gravatar }}" alt="{{ email }}" class="avatar miniavatar" />&nbsp;
				{% else %}
					<img src="{{ userinfo[email].avatar }}" alt="{{ email }}" class="avatar miniavatar" />&nbsp;
				{% endif %}

				{{ email }}
			</td>
			<td class="access" data-value="{{ access }}" {% if editedaccess[email] %} data-edited-value="{{ editedaccess[email].level }}" {% endif %}>
				{{ access }}
				{% if userinfo[email].managed_by %}
					<span class="badge bg-info">Managed by {{ userinfo[email].managed_by }}</span>
				{% elseif not has_domain_admin and email == user.email %}
				    {# TODO: Prompt for this? #}
					<button type="submit" name="removeselfaccess" value="true" class="btn btn-sm btn-danger" data-action="removeselfaccess" role="button">Leave Domain</button>
				{% endif %}
			</td>
			{% if has_domain_admin %}
				<td class="actions">
					{% if (hasHigherAccess(access) or email == user.email) and not userinfo[email].managed_by %}
						<button type="button" data-action="editaccess" class="btn btn-sm btn-success" role="button" data-needs-elevation>Edit</button>
					{% endif %}
				</td>
			{% endif %}
		</tr>
		{% endfor %}

		{% for new in newaccess %}
		<tr class="new form-group" data-edited="true">
			<td class="who" data-edited-value="{{ new.who }}"></td>
			<td class="access" data-edited-value="{{ new.level }}"></td>
			<td>
				<button type="button" class="btn btn-sm btn-danger" data-action="editaccess" role="button">Edit</button>
				<button type="button" class="btn btn-sm btn-danger" data-action="deleteaccess" role="button">Cancel</button>
			</td>
		</tr>
		{% endfor %}
	</tbody>
</table>

{% if has_domain_admin %}
	<button type="button" data-action="addaccess" class="btn btn-success" role="button" data-needs-elevation>Add Access</button>
	<button type="submit" class="btn btn-primary" role="button" data-needs-elevation>Update Access</button>
{% endif %}
</form>

{% if has_domain_write and domainkeys is not null %}
<br><br>

<H2>Domain API Keys</H2>

<p>Domain API Keys are special API Keys used to allow access to only a single-domain rather than a whole account.</p>

<table id="apikeys" class="table table-striped table-bordered">
	<thead>
		<tr>
			<th class="key">Key</th>
			<th class="description">Description</th>
			<th class="recordregex">Record Regex</th>
			<th class="domains_write">Domain Write</th>
			<th class="actions">Actions</th>
		</tr>
	</thead>
	<tbody>
		{% for key,keydata in domainkeys %}
		<tr data-value="{{ key }}">
			<td class="key">
				<span class="pointer" data-hiddenText="{{ key }}">
					{% if keydata.maskedkey %}
						{{ keydata.maskedkey }}
					{% else %}
						<em>Hidden - click to view</em>
					{% endif %}
				</span>
				<button type="button" class="btn btn-sm btn-outline-secondary ms-1 copykey" data-key="{{ key }}" title="Copy to clipboard">&#128203;</button>
				<br>
				<small><strong>Last Used:</strong> {% if keydata.lastused == 0 %}Never{% else %}{{ keydata.lastused | date }}{% endif %}</small>
			</td>
			<td class="description" data-text data-name="description" data-value="{{ keydata.description }}">
				{{ keydata.description }}
			</td>
			<td class="recordregex" data-text data-name="recordregex" data-value="{{ keydata.recordregex }}">
				{{ keydata.recordregex }}
			</td>
			<td class="domains_write" data-radio data-name="domains_write" data-value="{{ keydata.domains_write | yesno }}">
				{% if keydata.domains_write == 'true' %}
					<span class="badge bg-success">Yes</span>
				{% else %}
					<span class="badge bg-danger">No</span>
				{% endif %}
			</td>
			<td class="actions">
				<button type="button" data-action="editkey" class="btn btn-sm btn-success" role="button" data-needs-elevation>Edit</button>
				<button type="button" data-action="savekey" class="d-none btn btn-sm btn-success" role="button" data-needs-elevation>Save</button>
				<button type="button" data-action="deletekey" class="btn btn-sm btn-danger" role="button" data-needs-elevation>Delete</button>

				<form class="d-inline form-inline editkeyform" method="post" action="{{ url("#{pathprepend}/domain/#{domain.domain}/editkey/" ~ key) }}">
					<input type="hidden" name="csrftoken" value="{{csrftoken}}">
				</form>
				<form class="d-inline form-inline deletekeyform" method="post" action="{{ url("#{pathprepend}/domain/#{domain.domain}/deletekey/" ~ key) }}">
					<input type="hidden" name="csrftoken" value="{{csrftoken}}">
				</form>
			</td>
		</tr>
		{% endfor %}
	</tbody>
</table>

<button type="button" id="showaddkey" class="btn btn-success mt-3" role="button">Add Domain Key</button>

<div class="card mt-3 d-none" id="addkeycard">
	<div class="card-header">Add Domain Key</div>
	<div class="card-body">
		<form method="post" action="{{ url("#{pathprepend}/domain/#{domain.domain}/addkey") }}" id="addkeyform">
			<input type="hidden" name="csrftoken" value="{{csrftoken}}">
			<div class="row g-3">
				<div class="col-md-6">
					<label for="addkey_description" class="form-label">Description</label>
					<input class="form-control" type="text" name="description" id="addkey_description" value="" placeholder="Key description...">
				</div>
				<div class="col-md-6">
					<label for="addkey_recordregex" class="form-label">Record Regex</label>
					<input class="form-control font-monospace" type="text" name="recordregex" id="addkey_recordregex" value="">
				</div>
				<div class="col-md-12">
					<div class="d-flex flex-column gap-2">
						<div class="d-flex align-items-center">
							<span class="me-2" style="min-width: 10em;">Domain Write</span>
							<div class="btn-group" role="group">
								<input type="radio" class="btn-check" name="domains_write" id="add_domains_write_yes" value="true" autocomplete="off">
								<label class="btn btn-sm btn-outline-success" for="add_domains_write_yes">Yes</label>
								<input type="radio" class="btn-check" name="domains_write" id="add_domains_write_no" value="false" autocomplete="off" checked>
								<label class="btn btn-sm btn-outline-danger" for="add_domains_write_no">No</label>
							</div>
						</div>
					</div>
				</div>
			</div>
			<div class="mt-3">
				<button type="submit" class="btn btn-success" role="button" data-needs-elevation>Add</button>
				<button type="button" id="canceladdkey" class="btn btn-warning" role="button">Cancel</button>
			</div>
		</form>
	</div>
</div>

{% embed 'blocks/modal_confirm.tpl' with {'id': 'confirmDeleteKey'} only %}
	{% block title %}
		Delete Domain Key
	{% endblock %}

	{% block body %}
		Are you sure you want to delete this Domain Key?
		<br><br>
		Deleting this key will cause any applications using it to no longer have access to the api.
		<br><br>
		This can not be undone and any applications will need to be updated to use a new key.
	{% endblock %}
{% endembed %}

{% endif %}

{% if has_domain_write and domainhooks is not null %}
<br><br>

<H2>Domain Web Hooks</H2>

<p>Web Hooks will be called when changes are made to the domain.</p>

<table id="domainhooks" class="table table-striped table-bordered">
	<thead>
		<tr>
			<th class="url">Url</th>
			<th class="password">Password</th>
			<th class="disabled">Disabled</th>
			<th class="actions">Actions</th>
		</tr>
	</thead>
	<tbody>
		{% for hookid,hookdata in domainhooks %}
		<tr data-value="{{ hookid }}">
			<td class="url" data-text data-name="url" data-value="{{ hookdata.url }}">
				{{ hookdata.url }}
			</td>
			<td class="password" data-text data-name="password" data-value="{{ hookdata.password }}">
				{{ hookdata.password }}
			</td>
			<td class="disabled" data-radio data-name="disabled" data-value="{{ hookdata.disabled | yesno }}">
				{% if hookdata.disabled == 'true' %}
					<span class="badge bg-danger">Yes</span>
				{% else %}
					<span class="badge bg-success">No</span>
				{% endif %}
			</td>
			<td class="actions">
				<button type="button" data-action="edithook" class="btn btn-sm btn-success" role="button" data-needs-elevation>Edit</button>
				<button type="button" data-action="savehook" class="d-none btn btn-sm btn-success" role="button" data-needs-elevation>Save</button>
				<button type="button" data-action="deletehook" class="btn btn-sm btn-danger" role="button" data-needs-elevation>Delete</button>

				<form class="d-inline form-inline edithookform" method="post" action="{{ url("#{pathprepend}/domain/#{domain.domain}/edithook/" ~ hookid) }}">
					<input type="hidden" name="csrftoken" value="{{csrftoken}}">
				</form>
				<form class="d-inline form-inline deletehookform" method="post" action="{{ url("#{pathprepend}/domain/#{domain.domain}/deletehook/" ~ hookid) }}">
					<input type="hidden" name="csrftoken" value="{{csrftoken}}">
				</form>
			</td>
		</tr>
		{% endfor %}
	</tbody>
</table>

<button type="button" id="showaddhook" class="btn btn-success mt-3" role="button">Add Domain Hook</button>

<div class="card mt-3 d-none" id="addhookcard">
	<div class="card-header">Add Domain Hook</div>
	<div class="card-body">
		<form method="post" action="{{ url("#{pathprepend}/domain/#{domain.domain}/addhook") }}" id="addhookform">
			<input type="hidden" name="csrftoken" value="{{csrftoken}}">
			<div class="row g-3">
				<div class="col-md-6">
					<label for="addhook_url" class="form-label">URL</label>
					<input class="form-control" type="text" name="hookurl" id="addhook_url" value="" placeholder="Hook URL...">
				</div>
				<div class="col-md-6">
					<label for="addhook_password" class="form-label">Password</label>
					<input class="form-control" type="text" name="hookpassword" id="addhook_password" value="" placeholder="Hook Password">
				</div>
			</div>
			<div class="mt-3">
				<button type="submit" class="btn btn-success" role="button" data-needs-elevation>Add</button>
				<button type="button" id="canceladdhook" class="btn btn-warning" role="button">Cancel</button>
			</div>
		</form>
	</div>
</div>

{% embed 'blocks/modal_confirm.tpl' with {'id': 'confirmDeleteHook'} only %}
	{% block title %}
		Delete Domain Hook
	{% endblock %}

	{% block body %}
		Are you sure you want to delete this Domain Hook?
		<br><br>
		Deleting this hook will cause it to no longer be triggered when changes are made to this domain.
		<br><br>
		This can not be undone
	{% endblock %}
{% endembed %}
{% endif %}

<script src="{{ url('/assets/domains.js') }}"></script>
