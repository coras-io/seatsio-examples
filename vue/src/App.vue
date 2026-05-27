<template>
  <main style="font-family: sans-serif; max-width: 900px; margin: 0 auto; padding: 16px">
    <h1>Coras + seats.io (Vue)</h1>
    <p>Event: {{ config.eventId }} / instance: {{ config.instanceId }}</p>

    <p v-if="loading">Loading seat data from the Coras API...</p>
    <p v-else-if="error" style="color: #c92a2a">{{ error }}</p>

    <!--
      The chart, rendered once the API data is ready. Categories, prices and availability all
      come from chartData, not from seats.io.
      Size it on the wrapper div: a style on the component leaks into the seats.io config and is
      rejected ("Keys [height] not allowed").
    -->
    <div v-if="chartData" style="height: 600px">
      <SeatsioSeatingChart
        :region="config.region"
        :workspaceKey="config.seatsioPublicKey"
        :event="config.instanceId"
        :categories="chartData.categories"
        :objectCategories="chartData.objectCategories"
        :selectableObjects="selectableObjects"
        :pricing="chartData.pricing"
        :priceFormatter="priceFormatter"
        :showRowLabels="true"
        :showRowLines="true"
        @object-selected="onObjectSelected"
        @object-deselected="onObjectDeselected"
      />
    </div>
  </main>
</template>

<script>
import { SeatsioSeatingChart } from '@seatsio/seatsio-vue'
import { config, fetchInstance, fetchSeats, buildChartData } from './coras'

export default {
  name: 'App',
  components: { SeatsioSeatingChart },
  data() {
    return { config, chartData: null, loading: true, error: '' }
  },
  computed: {
    // only the seats the API returned are selectable
    selectableObjects() {
      return this.chartData ? Object.keys(this.chartData.objectCategories) : []
    }
  },
  async created() {
    try {
      // call the API first, then transform into chart inputs
      const [instance, seatsResponse] = await Promise.all([fetchInstance(), fetchSeats()])
      const priceBands = instance.price_bands || []
      this.chartData = buildChartData(seatsResponse, priceBands)
    } catch (e) {
      this.error = e.message
    } finally {
      this.loading = false
    }
  },
  methods: {
    priceFormatter(price) {
      // minor units, so 7500 becomes GBP 75.00
      return `${config.currency} ${(price / 100).toFixed(2)}`
    },
    // demo only: log instead of making a reservation call
    onObjectSelected(object) {
      console.log('selected', object.label, 'category', object.category && object.category.label)
    },
    onObjectDeselected(object) {
      console.log('deselected', object.label)
    }
  }
}
</script>
