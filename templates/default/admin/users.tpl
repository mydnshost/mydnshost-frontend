<H1>User List</H1>

<input type="hidden" id="csrftoken" value="{{csrftoken}}">
<input class="form-control" data-search-top="table#userlist" value="" placeholder="Search..."><br>

{% if hasPermission(['manage_users']) %}
<div class="row mb-2">
	<div class="col">
		<div class="float-end">
			<a class="btn btn-success" href="{{ url('/admin/users/create') }}" data-action="addNewUser" data-needs-elevation>Add User</a>
		</div>
	</div>
</div>
{% endif %}

<table id="userlist" class="table table-striped table-bordered">
	<thead>
		<tr>
			<th class="id">ID</th>
			<th class="email">Email</th>
			<th class="realname">Realname</th>
			<th class="access">Access</th>
			<th class="permissions">Permissions</th>
			<th class="state">Disabled</th>
			<th class="actions">Actions</th>
		</tr>
	</thead>
	<tbody>
		{% for userinfo in users %}
		<tr data-searchable-value="{{ userinfo.email }}">
			<td class="id">
				{{ userinfo.id }}
			</td>
			<td class="email">
				{% if userinfo.avatar == 'gravatar' %}
					<img src="{{ userinfo.email | gravatar }}" alt="{{ userinfo.realname }}" class="avatar miniavatar" />&nbsp;
				{% elseif userinfo.avatar == 'none' %}
					<img src="{{ 'none' | gravatar }}" alt="{{ userinfo.realname }}" class="avatar miniavatar" />&nbsp;
				{% else %}
					<img src="{{ userinfo.avatar }}" alt="{{ userinfo.realname }}" class="avatar miniavatar" />&nbsp;
				{% endif %}
				{{ userinfo.email }}
			</td>
			<td class="realname">
				{{ userinfo.realname }}
				<span class="action {% if userinfo.disabled != 'true' %}d-none{% endif %}" data-showsuspend="Yes">
					<button type="button" data-extra-prompt="Suspend Reason:" data-user-action="suspendreason" data-user="{{ userinfo.id }}" class="btn btn-sm btn-primary float-end" data-needs-elevation>Set Suspend Reason</button>
				</span>
				<span class="action {% if userinfo.disabled != 'true' or not userinfo.disabledreason %}d-none{% endif %}" data-showsuspend="Yes" data-show-when-reason>
					<br>
					<span class="small muted">(<strong>Disabled:</strong> <span class="value" data-raw="yes" data-field="disabledreason">{{ userinfo.disabledreason }}</span>)</span>
				</span>
				{% if userinfo.unverified %}
					<br>
					<button data-user-action="resendwelcome" data-user="{{ userinfo.id }}" class="btn btn-sm btn-primary" data-needs-elevation>Resend Welcome Email</button>
				{% endif %}
				{% if userinfo.sso %}
					<br>
					<span class="badge {{ userinfo.sso.stale or not userinfo.sso.available ? 'bg-danger' : 'bg-info' }}">SSO: {{ userinfo.sso.name }}{% if not userinfo.sso.available %} (Not configured){% elseif userinfo.sso.stale %} (No longer valid){% endif %}</span>
					{% if userinfo.sso.lastlogin %}
						<span class="small muted">(Last login: {{ userinfo.sso.lastlogin | date('r') }})</span>
					{% endif %}
				{% endif %}
				{% if userinfo.pendingreset %}
					<br>
					<span class="small muted">(Password reset pending)</span>
				{% endif %}
				{% if userinfo.acceptterms is defined %}
					<br>
					{% if not userinfo.acceptterms %}
						{% if userinfo.termstime < 0 %}
							<span class="small muted text-danger">(<strong>User has not accepted terms.</strong>)</span>
						{% else %}
							<span class="small muted text-warning">(User accepted older version of terms at {{ userinfo.termstime | date('r') }})</span>
						{% endif %}
					{% else %}
						<span class="small muted text-success">(User accepted terms at {{ userinfo.termstime | date('r') }})</span>
					{% endif %}
				{% endif %}
			</td>
			<td class="access">
				<ul>
					{% if userinfo.accesscount is empty %}
						<li> None
					{% else %}
						{% for access,count in userinfo.accesscount %}
							<li> <strong>{{ access }}</strong> {{ count }}
						{% endfor %}
					{% endif %}
				</ul>
			</td>
			<td class="permissions">
				<div class="permissionsText">
					{% if userinfo.permissions|keys|length > 0 %}
						<div class="permissionsList mb-2"> {{ userinfo.permissions | keys | join(', ') }} </div>
					{% endif %}
					{% if hasPermission(['manage_permissions']) %}
						<button data-action="editpermissions" class="btn btn-sm btn-info" data-needs-elevation>Edit Permissions</button>
					{% endif %}
				</div>
				<div class="permissionsEdit d-none">
					<table class="permissionsTable table table-sm mb-2">
					{% for permission in validPermissions %}
						<tr>
							<td class="name">
								{{ permission }}
							</td>
							<td class="toggle">
								{% if permission in userinfo.sso.managedpermissions | default([]) %}
									<span class="badge {% if userinfo.permissions[permission] == 'true' %}bg-primary{% else %}bg-secondary{% endif %}" title="Managed by {{ userinfo.sso.name }}">{{ userinfo.permissions[permission] | yesno }}</span>
								{% elseif permission == "system_audit_log" %}
									{% if hasPermission(['manage_permissions']) and ((hasPermission(['system_audit_log']) and userinfo.email != user.email) or (not anyoneHasAuditLog and userinfo.permissions[permission] != 'true')) %}
										<div class="form-check form-switch mb-0">
											<input class="form-check-input" type="checkbox" role="switch"
												data-permission="{{ permission }}" data-user="{{ userinfo.id }}"
												{% if userinfo.permissions[permission] == 'true' %}checked{% endif %}
												data-needs-elevation>
										</div>
									{% else %}
										<span class="badge {% if userinfo.permissions[permission] == 'true' %}bg-primary{% else %}bg-secondary{% endif %}">{{ userinfo.permissions[permission] | yesno }}</span>
									{% endif %}
								{% elseif (userinfo.email != user.email or (permission != "manage_permissions" and permission != "manage_users")) and hasPermission(['manage_permissions']) %}
									<div class="form-check form-switch mb-0">
										<input class="form-check-input" type="checkbox" role="switch"
											data-permission="{{ permission }}" data-user="{{ userinfo.id }}"
											{% if userinfo.permissions[permission] == 'true' %}checked{% endif %}
											data-needs-elevation>
									</div>
								{% else %}
									<span class="badge {% if userinfo.permissions[permission] == 'true' %}bg-primary{% else %}bg-secondary{% endif %}">{{ userinfo.permissions[permission] | yesno }}</span>
								{% endif %}
							</td>
						</tr>
					{% endfor %}
					</table>
					<button data-action="closepermissions" class="btn btn-sm btn-secondary">Done</button>
				</div>
			</td>
			<td class="state">
				<span class="value badge {% if userinfo.disabled == 'true' %}bg-success{% else %}bg-danger{% endif %}" data-field="disabled" data-class-yes="bg-success" data-class-no="bg-danger">
					{{ userinfo.disabled | yesno }}
				</span>
				{% if userinfo.email != user.email and hasPermission(['manage_users']) %}
					<span class="action {% if userinfo.disabled != 'true' %}d-none{% endif %}" data-showsuspend="Yes">
						<button type="button" data-user-action="unsuspend" data-user="{{ userinfo.id }}" class="btn btn-sm btn-info float-end" data-needs-elevation>Unsuspend</button>
					</span>
					<span class="action {% if userinfo.disabled == 'true' %}d-none{% endif %}" data-showsuspend="No">
						<button type="button" data-user-action="suspend" data-user="{{ userinfo.id }}" class="btn btn-sm btn-warning float-end" data-needs-elevation>Suspend</button>
					</span>
				{% endif %}
			</td>
			<td class="actions">
				{% if userinfo.email != user.email and hasPermission(['impersonate_users']) %}
					<a href="{{ url('/impersonate/user/' ~ userinfo.id) }}" class="btn btn-sm btn-success" data-needs-elevation>Impersonate</a>
				{% endif %}

				{% if hasPermission(['manage_domains']) %}
					<a href="{{ url('/admin/domains/user/' ~ userinfo.id) }}" class="btn btn-sm btn-primary">Domains</a>
				{% endif %}

				{% if userinfo.sso %}
					<button data-action="unlinksso" data-id="{{ userinfo.id }}" data-provider="{{ userinfo.sso.name }}" class="btn btn-sm btn-warning" data-needs-elevation>Unlink SSO</button>
				{% endif %}

				{% if userinfo.email != user.email %}
					<button data-action="deleteuser" data-id="{{ userinfo.id }}" class="btn btn-sm btn-danger" data-needs-elevation>Delete</button>
				{% endif %}
			</td>
		</tr>
		{% endfor %}
	</tbody>
</table>

{% embed 'blocks/modal_confirm.tpl' with {'id': 'confirmDelete'} only %}
	{% block title %}
		Delete User
	{% endblock %}

	{% block body %}
		Are you sure you want to delete this user?
		<br><br>
		This will change all of their owned domains to unowned.
	{% endblock %}
{% endembed %}


{% embed 'blocks/modal_confirm.tpl' with {'id': 'confirmUnlink'} only %}
	{% block title %}
		Unlink SSO
	{% endblock %}

	{% block body %}
		Are you sure you want to unlink this user from <span class="provider"></span>?
		<br><br>
		They will be logged out, and sent an email to set a new password (unless they are an admin managed user, in which case you will need to set one for them). Any 2FA keys and passkeys that they had before they were linked will work again.
		<br><br>
		They will keep the permissions and access to domains that they currently have.
	{% endblock %}
{% endembed %}

{% if hasPermission(['manage_users']) %}
	{% embed 'blocks/modal_confirm.tpl' with {'id': 'createUser', 'large': true, 'csrftoken': csrftoken} only %}
		{% block title %}
			Add User
		{% endblock %}

		{% block body %}
			<form id="adduser" method="post" action="{{ url('/admin/users/create') }}">
				<input type="hidden" name="csrftoken" value="{{csrftoken}}">
				<div class="form-group row mb-3">
					<label for="email" class="col-3 col-form-label">Email Address</label>
					<div class="col-9">
						<input class="form-control" type="email" value="" id="email" name="email">
					</div>
				</div>
				<div class="form-group row mb-3">
					<label for="realname" class="col-3 col-form-label">Real Name</label>
					<div class="col-9">
						<input class="form-control" type="text" value="" id="realname" name="realname">
					</div>
				</div>

				<div class="form-check">
					<label class="form-check-label">
						<input type="radio" class="form-check-input" name="registerUser" id="registerUserAuto" value="registerUserAuto" checked>
						Send user a registration email to let them pick their own password.
					</label>
				</div>

				<div class="form-check mb-3">
					<label class="form-check-label">
						<input type="radio" class="form-check-input" name="registerUser" id="registerUserManual" value="registerUserManual">
						Choose a password for the new user and do not send them a welcome email.
					</label>
				</div>

				<div class="form-group row mb-3 registerUserManual d-none">
					<label for="password" class="col-3 col-form-label">Password</label>
					<div class="col-9">
						<input class="form-control" type="password" value="" id="password" name="password" disabled>
					</div>
				</div>

				<div class="form-group row mb-3 registerUserManual d-none">
					<label for="confirmpassword" class="col-3 col-form-label">Confirm Password</label>
					<div class="col-9">
						<input class="form-control" type="password" value="" id="confirmpassword" name="confirmpassword" disabled>
					</div>
				</div>
			</form>
		{% endblock %}

		{% block buttons %}
			<button type="button" data-action="cancel" class="btn btn-primary" data-bs-dismiss="modal">Cancel</button>
			<button type="button" data-action="ok" class="btn btn-success">Ok</button>
		{% endblock %}
	{% endembed %}
{% endif %}

<script src="{{ url('/assets/admin_users.js') }}"></script>
