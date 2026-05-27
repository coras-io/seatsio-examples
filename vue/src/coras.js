// Coras API calls and the transform into seats.io chart inputs.
// Plain JS, mirrors lib/coras.dart in the Flutter example.

export const config = {
  // From .env (copy .env.example). Kept out of source so the repo does not hardcode
  // an API host or distributor id.
  apiBase: import.meta.env.VITE_CORAS_API_BASE,
  distributorId: import.meta.env.VITE_CORAS_DISTRIBUTOR_ID,
  apiVersion: 'v2',

  // seats.io public key (safe to expose) and workspace region: eu | na | sa | oc
  seatsioPublicKey: '18511d38-1ee3-44ea-86d6-a8fcad5fe598',
  region: 'eu',

  // sandbox test data: [TEST] The Lion King on 2026-05-31 19:30.
  // instanceId is also the seats.io event key.
  eventId: 'dcf9ff63ab58ce482597dabfe9e27223',
  date: '2026-05-31',
  instanceId: '5c5677e4bf1d2aaa896fc740ab96a06a',

  language: 'en',
  currency: 'GBP'
}

// seats.io needs a color per category.
const COLORS = [
  '#5c7cfa', '#37b24d', '#f59f00', '#e64980', '#7048e8',
  '#1098ad', '#f76707', '#82c91e', '#e8590c', '#ae3ec9'
]

function apiUrl(path) {
  return `${config.apiBase}/${config.apiVersion}/${path}`
}

async function apiGet(path, params = {}) {
  const url = new URL(apiUrl(path))
  Object.entries(params).forEach(([k, v]) => url.searchParams.set(k, v))
  const res = await fetch(url, {
    headers: {
      'Content-Type': 'application/json',
      'Coras-Distributor': config.distributorId // tells the API which distributor is asking
    }
  })
  if (!res.ok) throw new Error(`Coras API ${res.status} for ${path}`)
  return res.json()
}

// 1. Pick our instance from the date-filtered listing and read its price bands.
// The single-instance endpoint needs a Booking-Session header, so we skip it.
export async function fetchInstance() {
  const data = await apiGet(`theater-events/${config.eventId}`, {
    date_start: config.date,
    date_end: config.date,
    language_code: config.language
  })
  const instance = (data.instances || []).find(i => i.instance_id === config.instanceId)
  if (!instance) throw new Error(`No instance ${config.instanceId} on ${config.date}`)
  return instance
}

// 2. Available seats, grouped by category_id (which is the price band id).
export function fetchSeats() {
  return apiGet(`theater-events/${config.eventId}/instances/${config.instanceId}/seats`, {
    language_code: config.language
  })
}

// 3. Build the seats.io chart inputs. We only categorize available seats; App.vue then
// passes selectableObjects so the rest cannot be selected.
// seatsResponse looks like: [{ category_id, seats: { "DRESS CIRCLE-A-6": {...} } }]
export function buildChartData(seatsResponse, priceBands) {
  // category_id is a number, but seats.io category keys are strings, so we stringify it.
  const objectCategories = {} // seat label -> category id (available seats only)
  const usedCategoryIds = [] // raw numeric ids, used to look up the price band

  seatsResponse.forEach(group => {
    if (!usedCategoryIds.includes(group.category_id)) usedCategoryIds.push(group.category_id)
    Object.keys(group.seats).forEach(seatLabel => {
      objectCategories[seatLabel] = String(group.category_id)
    })
  })

  // categories and pricing, only for categories that have available seats
  const categories = []
  const pricing = []
  usedCategoryIds.forEach((categoryId, index) => {
    const band = priceBands.find(b => b.id === categoryId)
    // price and label live inside price_types; take the first one
    const priceType = band && band.price_types && band.price_types[0]
    categories.push({
      key: String(categoryId),
      label: (band && band.price_category) || (band && band.section_name) || String(categoryId),
      color: COLORS[index % COLORS.length]
    })
    const price = priceType && priceType.price && priceType.price[config.currency]
    if (price != null) {
      // minor units (7500 = 75.00); priceFormatter divides by 100.
      // priceType.min_full_price[currency] would add the booking fee.
      pricing.push({ category: String(categoryId), price: Number(price) })
    }
  })

  return { objectCategories, categories, pricing }
}
