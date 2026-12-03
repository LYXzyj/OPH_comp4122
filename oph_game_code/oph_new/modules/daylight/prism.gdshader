shader_type canvas_item;
uniform vec2 extent=vec2(300.,100.);
uniform int treatment=0;
uniform float energy=0.;
void fragment(){
	vec2 p=UV*extent;
	float corner=min(min(extent.x,extent.y)*.24,14.);
	float cut=min(min(p.x,p.y), min(extent.x-p.x,extent.y-p.y));
	cut=min(cut,min(p.x+p.y-corner,extent.x+extent.y-p.x-p.y-corner)*.707);
	float diagonal=UV.x+.46*UV.y;
	float facet=smoothstep(.70,.705,diagonal)-smoothstep(.93,.935,diagonal);
	float gleam=pow(max(0.,1.-abs(diagonal-.45)*1.45),4.);
	vec3 ice=mix(vec3(.96,.985,1.),vec3(.67,.83,1.),UV.y*.67+UV.x*.14);
	ice+=facet*.038+gleam*.04;
	float alpha=.92;
	if(treatment==1){
		ice=mix(vec3(.99,1.,1.),vec3(.62,.84,1.),UV.y)+facet*.07;
		alpha=.97;
	}
	if(treatment==2){
		ice=mix(vec3(.14,.57,1.),vec3(.07,1.,.99),UV.x*.55+UV.y*.45)+gleam*.16;
		alpha=1.;
	}
	ice=mix(ice,vec3(.52,.95,1.),energy*.37);
	ice=mix(ice,vec3(.23,.75,1.),.65*(1.-smoothstep(1.,3.,cut)));
	ice=mix(ice,vec3(.98,1.,1.),1.-smoothstep(.2,1.5,abs(cut-1.)));
	COLOR=vec4(ice,alpha*smoothstep(-.4,.8,cut))*COLOR;
}
