{% if domain.delegation.state is defined and domain.delegation.state in ['missing', 'incomplete'] %}
	<span class="badge delegationstate state-{{ domain.delegation.state }}" title="Delegation from parent domain: {{ domain.delegation.state }}">NS</span>
{% endif %}
