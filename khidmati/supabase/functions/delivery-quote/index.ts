
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  const respond = (body: Record<string, unknown>, status = 200) =>
    new Response(JSON.stringify(body), {
      status,
      headers: {
        ...corsHeaders,
        'Content-Type': 'application/json',
      },
    });

  if (request.method !== 'POST') {
    return respond({ error: 'Method not allowed' }, 405);
  }

  try {
    const authHeader = request.headers.get('Authorization');

    if (!authHeader?.startsWith('Bearer ')) {
      return respond({ error: 'Authentication required' }, 401);
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;

    const apiHeaders = {
      'apikey': supabaseAnonKey,
      'Authorization': authHeader,
    };

    const userResponse = await fetch(
      `${supabaseUrl}/auth/v1/user`,
      { headers: apiHeaders },
    );

    if (!userResponse.ok) {
      return respond({ error: 'Invalid session' }, 401);
    }

    const authUser = await userResponse.json();

    if (!authUser?.id) {
      return respond({ error: 'Invalid session' }, 401);
    }

    const body = await request.json();

    const businessId = body.business_id;
    const latitude = body.delivery_latitude;
    const longitude = body.delivery_longitude;

    if (
      typeof businessId !== 'string' ||
      typeof latitude !== 'number' ||
      typeof longitude !== 'number' ||
      !Number.isFinite(latitude) ||
      !Number.isFinite(longitude) ||
      latitude < -90 ||
      latitude > 90 ||
      longitude < -180 ||
      longitude > 180
    ) {
      return respond({ error: 'Invalid delivery location' }, 400);
    }

    const profileUrl = new URL(`${supabaseUrl}/rest/v1/profiles`);
    profileUrl.searchParams.set('select', 'governorate,district');
    profileUrl.searchParams.set('id', `eq.${authUser.id}`);

    const profileResponse = await fetch(profileUrl, {
      headers: {
        ...apiHeaders,
        'Accept': 'application/vnd.pgrst.object+json',
      },
    });

    if (!profileResponse.ok) {
      return respond({ error: 'Customer area unavailable' }, 400);
    }

    const profile = await profileResponse.json();

    if (!profile?.governorate || !profile?.district) {
      return respond({ error: 'Customer area unavailable' }, 400);
    }

    const businessUrl = new URL(`${supabaseUrl}/rest/v1/businesses`);
    businessUrl.searchParams.set(
      'select',
      'id,governorate,district,latitude,longitude,is_verified,is_open',
    );
    businessUrl.searchParams.set('id', `eq.${businessId}`);

    const businessResponse = await fetch(businessUrl, {
      headers: {
        ...apiHeaders,
        'Accept': 'application/vnd.pgrst.object+json',
      },
    });

    if (!businessResponse.ok) {
      return respond({ error: 'Business not found' }, 404);
    }

    const business = await businessResponse.json();

    if (!business.is_verified || !business.is_open) {
      return respond({ error: 'Business is closed' }, 400);
    }

    if (
      business.governorate !== profile.governorate ||
      business.district !== profile.district
    ) {
      return respond({ error: 'Business outside your area' }, 403);
    }

    if (
      typeof business.latitude !== 'number' ||
      typeof business.longitude !== 'number'
    ) {
      return respond({ error: 'Business location unavailable' }, 400);
    }

    // OSRM public server is for development testing only.
    const routeUrl =
      `https://router.project-osrm.org/route/v1/driving/` +
      `${business.longitude},${business.latitude};${longitude},${latitude}` +
      `?overview=false`;

    const routeResponse = await fetch(routeUrl, {
      headers: { 'User-Agent': 'Khidmati-Development/1.0' },
      signal: AbortSignal.timeout(12000),
    });

    if (!routeResponse.ok) {
      return respond({ error: 'Routing service unavailable' }, 503);
    }

    const routeData = await routeResponse.json();

    if (routeData.code !== 'Ok' || !routeData.routes?.length) {
      return respond({ error: 'No driving route found' }, 422);
    }

    const distanceKm = routeData.routes[0].distance / 1000;
    const durationMinutes = routeData.routes[0].duration / 60;

    if (
      !Number.isFinite(distanceKm) ||
      distanceKm < 0 ||
      distanceKm > 1000
    ) {
      return respond({ error: 'Invalid route distance' }, 422);
    }

    let deliveryFee: number;

    if (distanceKm <= 3) {
      deliveryFee = 1000;
    } else if (distanceKm <= 5) {
      deliveryFee = 2000;
    } else if (distanceKm <= 7) {
      deliveryFee = 3000;
    } else {
      deliveryFee = 3000 + Math.ceil((distanceKm - 7) / 2) * 1000;
    }

    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

    if (!serviceKey) {
      return respond({ error: 'Server configuration unavailable' }, 500);
    }

    const saveResponse = await fetch(
      `${supabaseUrl}/rest/v1/rpc/save_delivery_quote`,
      {
        method: 'POST',
        headers: {
          'apikey': serviceKey,
          'Authorization': `Bearer ${serviceKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          p_customer_id: authUser.id,
          p_business_id: businessId,
          p_delivery_latitude: latitude,
          p_delivery_longitude: longitude,
          p_distance_km: distanceKm,
        }),
      },
    );

    if (!saveResponse.ok) {
      return respond({ error: 'Unable to save delivery quote' }, 503);
    }

    const quoteId = await saveResponse.json();

    if (typeof quoteId !== 'string') {
      return respond({ error: 'Invalid saved quote' }, 500);
    }

    return respond({
      quote_id: quoteId,
      distance_km: Math.round(distanceKm * 100) / 100,
      duration_minutes: Math.round(durationMinutes),
      delivery_fee: deliveryFee,
      currency: 'IQD',
      note: 'السعر تقديري لحين تأكيد الطلب',
    });
  } catch (_error) {
    return respond({ error: 'Unable to calculate delivery quote' }, 500);
  }
});
