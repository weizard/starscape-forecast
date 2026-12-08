// OpenNext（Cloudflare Workers）設定。說明見 README「部署」與 https://opennext.js.org/cloudflare/caching
import { defineCloudflareConfig } from "@opennextjs/cloudflare";
import kvIncrementalCache from "@opennextjs/cloudflare/overrides/incremental-cache/kv-incremental-cache";
import memoryQueue from "@opennextjs/cloudflare/overrides/queue/memory-queue";

export default defineCloudflareConfig({
  // ISR 頁面與 fetch(..., { next: { revalidate } }) 的快取存在 KV（binding: NEXT_INC_CACHE_KV）。
  // 沒有這個設定時快取只活在單一 isolate 記憶體裡，天氣會變成幾乎每次都打 CWA。
  incrementalCache: kvIncrementalCache,
  // 過期後的背景重新產生：透過 WORKER_SELF_REFERENCE service binding 打回自己。
  // 本站流量小、只有時間型 revalidate（沒有 revalidateTag/revalidatePath），不需要 tag cache 或 Durable Object queue。
  queue: memoryQueue,
});
