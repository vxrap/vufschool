<script setup lang="ts">
import { computed } from 'vue'
import { statusLabel } from '@/labels'

const props = defineProps<{ status: string }>()

const tone = computed(
  () =>
    ({
      new: 'badge--sun',
      in_progress: 'badge--teal',
      trial: 'badge--violet',
      enrolled: 'badge--ok',
      declined: '',
      spam: 'badge--danger',
    })[props.status] ?? '',
)
</script>

<template>
  <span class="badge badge--dot" :class="tone">{{ statusLabel(status) }}</span>
</template>
