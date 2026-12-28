// Ambient occlusion for maya_graphics, first pass: how much is hidden, at half the size of the screen.
// Output: r = light that is left, gb = depth for the blur

sampler DepthSampler : register(s0); // distance along the view / 4000

float4 C0 : register(c0); // xy = tangent of half the field of view, z = radius in units, w = strength
float4 C1 : register(c1); // xy = size of a pixel of the depth, zw = size of the target in pixels
float4 C2 : register(c2); // x = where it starts to fade out, y = 1 / the length of that

#define SAMPLES 10
#define FAR 4000.0
#define MAX_RADIUS 0.12

float getDepth(float2 uv)
{
	return tex2D(DepthSampler, uv).x * FAR;
}

float3 getPosition(float2 uv, float depth)
{
	return float3((uv * 2 - 1) * C0.xy * depth, depth);
}

// the neighbour that's closer in depth, so edges of objects don't bend the normal
float3 getSlope(float3 position, float2 uv, float2 offset)
{
	float3 a = getPosition(uv + offset, getDepth(uv + offset)) - position;
	float3 b = position - getPosition(uv - offset, getDepth(uv - offset));

	return abs(a.z) < abs(b.z) ? a : b;
}

float2 packDepth(float depth)
{
	float value = saturate(depth / FAR) * 255;

	return float2(floor(value) / 255, frac(value));
}

float4 main(float2 uv : TEXCOORD0) : COLOR
{
	// different for every pixel in a block of 4x4, which is exactly what the blur averages
	float2 cell = floor(frac(floor(uv * C1.zw) / 4) * 4 + 0.5);
	float noise = frac((cell.x * 5 + cell.y * 7 + floor(cell.y / 2) * 2) / 16);

	// Pixels here are between two pixels of the depth. The position has to be from the same place as the depth, or flat
	// walls get stripes
	uv = (floor(uv * C1.zw * 2 + 0.25) + 0.5) * C1.xy;

	float depth = getDepth(uv);
	float3 position = getPosition(uv, depth);
	float3 normal = normalize(cross(getSlope(position, uv, float2(C1.x, 0)), getSlope(position, uv, float2(0, C1.y))));

	// towards the eyes
	normal *= dot(normal, position) > 0 ? -1 : 1;

	float2 radius = C0.z / (C0.xy * 2 * max(depth, 1));
	radius *= min(1, MAX_RADIUS / radius.x) * C1.zw * 2; // in pixels of the depth

	float hidden = 0;

	for (int i = 0; i < SAMPLES; i++)
	{
		float amount = (i + noise) / SAMPLES;
		float angle = (i * 0.381966 + noise) * 6.283185;
		float2 direction;
		sincos(angle, direction.y, direction.x);

		float2 target = uv + floor(direction * amount * radius + 0.5) * C1.xy;
		float3 offset = getPosition(target, getDepth(target)) - position;
		float lengthSqr = dot(offset, offset);

		// things further away than the radius don't count, or everything would get a dark outline
		float range = saturate(1 - lengthSqr / (C0.z * C0.z));

		// the depth isn't exact, so nothing counts if it only sticks out a little
		hidden += range * range * saturate((dot(offset, normal) - 0.3 - depth * 0.002) / sqrt(lengthSqr + 0.01));
	}

	float light = saturate(1 - hidden / SAMPLES * C0.w);
	float fade = saturate((depth - C2.x) * C2.y);

	return float4(lerp(light * light, 1, fade), packDepth(depth), 1);
}
