/**
 * @LICENSE
 * Copyright 2026 RaoZiJun
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *    http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 *
 * Runtime Library Exception to the Apache 2.0 License:
 *
 * As an exception, if you use this Software to compile your source code and
 * portions of this Software are embedded into the binary product as a result,
 * you may redistribute such product without providing attribution as would
 * otherwise be required by Sections 4(a), 4(b) and 4(d) of the License.
 *
 * @file[zh-cn] lights_pars_begin  ShaderChunk GLSL 片段
 * @brief[zh-cn] ShaderChunk GLSL 片段: lights_pars_begin
 *
 * @file[en] lights_pars_begin  ShaderChunk GLSL fragment
 * @brief[en] ShaderChunk GLSL fragment: lights_pars_begin
 * 该 GLSL 片段由 ShaderLib 在构建完整着色器程序时按需拼接。
 * 在 bgfx4cj 渲染后端中,由 BgfxShader/BgfxShaderCache 在运行时
 * 拼接为完整 GLSL 源码后交给 bgfx4j 封装的 shaderc API 编译。
 */
package three.renderers.shaders.ShaderChunk

/**
 * lights_pars_begin GLSL 片段字符串
 *
 * 使用仓颉三引号多行字符串语法 `"""..."""`。
 */
public const lights_pars_begin: String = #"
uniform vec4 receiveShadow;  // bgfx4cj: vec4 而非 bool（渲染器用 BGFX_UNIFORM_VEC4 设置）

#if defined( USE_LIGHT_PROBES )

	uniform vec3 lightProbe[ 9 ];

#endif

// get the irradiance (radiance convolved with cosine lobe) at the point 'normal' on the unit sphere
// source: https://graphics.stanford.edu/papers/envmap/envmap.pdf
vec3 shGetIrradianceAt( in vec3 normal, in vec3 shCoefficients[ 9 ] ) {

	// normal is assumed to have unit length

	float x = normal.x, y = normal.y, z = normal.z;

	// band 0
	vec3 result = shCoefficients[ 0 ] * 0.886227;

	// band 1
	result += shCoefficients[ 1 ] * 2.0 * 0.511664 * y;
	result += shCoefficients[ 2 ] * 2.0 * 0.511664 * z;
	result += shCoefficients[ 3 ] * 2.0 * 0.511664 * x;

	// band 2
	result += shCoefficients[ 4 ] * 2.0 * 0.429043 * x * y;
	result += shCoefficients[ 5 ] * 2.0 * 0.429043 * y * z;
	result += shCoefficients[ 6 ] * ( 0.743125 * z * z - 0.247708 );
	result += shCoefficients[ 7 ] * 2.0 * 0.429043 * x * z;
	result += shCoefficients[ 8 ] * 0.429043 * ( x * x - y * y );

	return result;

}

vec3 getLightProbeIrradiance( const in vec3 lightProbe[ 9 ], const in vec3 normal ) {

	vec3 worldNormal = transformNormalByInverseViewMatrix( normal, viewMatrix );

	vec3 irradiance = shGetIrradianceAt( worldNormal, lightProbe );

	return irradiance;

}

vec3 getAmbientLightIrradiance( const in vec3 ambientLightColor ) {

	vec3 irradiance = ambientLightColor;

	return irradiance;

}

float getDistanceAttenuation( const in float lightDistance, const in float cutoffDistance, const in float decayExponent ) {

	// based upon Frostbite 3 Moving to Physically-based renderers
	// page 32, equation 26: E[window1]
	// https://seblagarde.files.wordpress.com/2015/07/course_notes_moving_frostbite_to_pbr_v32.pdf
	float distanceFalloff = 1.0 / max( pow( lightDistance, decayExponent ), 0.01 );

	if ( cutoffDistance > 0.0 ) {

		distanceFalloff *= pow2( saturate( 1.0 - pow4( lightDistance / cutoffDistance ) ) );

	}

	return distanceFalloff;

}

float getSpotAttenuation( const in float coneCosine, const in float penumbraCosine, const in float angleCosine ) {

	return smoothstep( coneCosine, penumbraCosine, angleCosine );

}

#if NUM_DIR_LIGHTS > 0

 struct DirectionalLight {
  vec3 direction;
  vec3 color;
 };

 void getDirectionalLightInfo( const in DirectionalLight directionalLight, out IncidentLight light ) {

  light.color = directionalLight.color;
  light.direction = directionalLight.direction;
  light.visible = true;

 }

#endif


#if NUM_POINT_LIGHTS > 0

 struct PointLight {
  vec3 position;
  vec3 color;
  float distance;
  float decay;
 };

 // light is an out parameter as having it as a return value caused compiler errors on some devices
 void getPointLightInfo( const in PointLight pointLight, const in vec3 geometryPosition, out IncidentLight light ) {

  vec3 lVector = pointLight.position - geometryPosition;

  light.direction = normalize( lVector );

  float lightDistance = length( lVector );

  light.color = pointLight.color;
  light.color *= getDistanceAttenuation( lightDistance, pointLight.distance, pointLight.decay );
  light.visible = any( notEqual( light.color, vec3(0.0, 0.0, 0.0) ) );

 }

#endif


#if NUM_SPOT_LIGHTS > 0

 struct SpotLight {
  vec3 position;
  vec3 direction;
  vec3 color;
  float distance;
  float decay;
  float coneCos;
  float penumbraCos;
 };

 // light is an out parameter as having it as a return value caused compiler errors on some devices
 void getSpotLightInfo( const in SpotLight spotLight, const in vec3 geometryPosition, out IncidentLight light ) {

  vec3 lVector = spotLight.position - geometryPosition;

  light.direction = normalize( lVector );

  float angleCos = dot( light.direction, spotLight.direction );

  float spotAttenuation = getSpotAttenuation( spotLight.coneCos, spotLight.penumbraCos, angleCos );

  if ( spotAttenuation > 0.0 ) {

   float lightDistance = length( lVector );

   light.color = spotLight.color * spotAttenuation;
   light.color *= getDistanceAttenuation( lightDistance, spotLight.distance, spotLight.decay );
   light.visible = any( notEqual( light.color, vec3(0.0, 0.0, 0.0) ) );

  } else {

   light.color = vec3(0.0, 0.0, 0.0);
   light.visible = false;

  }

 }

#endif


#if NUM_RECT_AREA_LIGHTS > 0

 struct RectAreaLight {
  vec3 color;
  vec3 position;
  vec3 halfWidth;
  vec3 halfHeight;
 };

 // Pre-computed values of LinearTransformedCosine approximation of BRDF
 // BRDF approximation Texture is 64x64
 uniform sampler2D ltc_1; // RGBA Float
 uniform sampler2D ltc_2; // RGBA Float

#endif


#if NUM_HEMI_LIGHTS > 0

 struct HemisphereLight {
  vec3 direction;
  vec3 skyColor;
  vec3 groundColor;
 };

 vec3 getHemisphereLightIrradiance( const in HemisphereLight hemiLight, const in vec3 normal ) {

  float dotNL = dot( normal, hemiLight.direction );
  float hemiDiffuseWeight = 0.5 * dotNL + 0.5;

  vec3 irradiance = mix( hemiLight.groundColor, hemiLight.skyColor, hemiDiffuseWeight );

  return irradiance;

 }

#endif

#include <lightprobes_pars_fragment>
"#
