// Ambient occlusion for maya_graphics, second pass: averages blocks of 4x4 without going over edges.
// Drawn over the screen, multiplied with what's already there

sampler OcclusionSampler : register(s0);
sampler DepthSampler : register(s1);

float4 C0 : register(c0); // xy = size of a pixel of the first pass

#define FAR 4000.0

float4 main(float2 uv : TEXCOORD0) : COLOR
{
	float depth = tex2D(DepthSampler, uv).x * FAR;
	float light = 0;
	float total = 0.0001;

	for (int x = 0; x < 4; x++)
	{
		for (int y = 0; y < 4; y++)
		{
			float3 pixel = tex2D(OcclusionSampler, uv + (float2(x, y) - 1.5) * C0.xy).xyz;
			float other = (pixel.y * 255 + pixel.z) / 255 * FAR;
			float weight = saturate(1 - abs(other - depth) / (2 + depth * 0.03));

			light += pixel.x * weight;
			total += weight;
		}
	}

	// nothing close enough in depth, better no shade than a wrong one
	light = total > 0.05 ? light / total : 1;

	return float4(light.xxx, 1);
}
