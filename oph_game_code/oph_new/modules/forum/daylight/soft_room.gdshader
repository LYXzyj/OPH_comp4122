shader_type canvas_item;
void fragment(){
 vec4 sum=vec4(0.);
 for(int x=-2;x<=2;x++){
  for(int y=-2;y<=2;y++){
   float weight=float(3-abs(x))*float(3-abs(y));
   sum+=texture(TEXTURE,UV+vec2(float(x),float(y))*0.0028)*weight;
  }
 }
 COLOR=sum/81.;
}