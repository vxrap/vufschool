<script setup lang="ts">
import { computed } from 'vue'

// Безопасный показ разметки **слово** (без v-html): как на сайте — жирным или жёлтым маркером.
const props = withDefaults(defineProps<{ text: string; mode?: 'bold' | 'mark' }>(), { mode: 'bold' })

const parts = computed(() =>
  props.text.split(/(\*\*[^*]+?\*\*)/g).filter(Boolean).map((chunk) => {
    const strong = chunk.startsWith('**') && chunk.endsWith('**') && chunk.length > 4
    return { strong, text: strong ? chunk.slice(2, -2) : chunk }
  }),
)
</script>

<template>
  <span>
    <template v-for="(part, index) in parts" :key="index">
      <template v-if="part.strong">
        <mark v-if="mode === 'mark'" class="mark">{{ part.text }}</mark>
        <b v-else>{{ part.text }}</b>
      </template>
      <template v-else>{{ part.text }}</template>
    </template>
  </span>
</template>

<style scoped>
mark {
  color: inherit;
}
</style>
