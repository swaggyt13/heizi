export interface ImageState {
  original: string | null;
  filtered: string | null;
  fileName: string;
}

export interface FilterConfig {
  brightness: number;
  contrast: number;
  grayscale: number;
}
