// onde o porte engrossa: braços, tronco e pernas; não mexe em cabeça, mãos e pés
float bulk_mask(vec3 bp, float bhead) {
	float ax = abs(bp.x);
	float arm = smoothstep(0.15, 0.25, ax) * step(1.2, bp.y);
	float m_arm = smoothstep(0.7, 0.6, ax);
	float m_body = smoothstep(0.1, 0.3, bp.y) * smoothstep(1.52, 1.44, bp.y);
	return mix(m_body, m_arm, arm) * (1.0 - step(0.5, bhead));
}
