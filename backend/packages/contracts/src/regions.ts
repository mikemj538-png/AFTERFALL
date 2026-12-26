export const REGIONS = ['sa-east', 'na-east', 'eu-west', 'ap-southeast'] as const;
export type RegionId = typeof REGIONS[number];

export interface PlayerRegionPreference {
  preferredRegion: RegionId;
  allowFallback: boolean;
}
