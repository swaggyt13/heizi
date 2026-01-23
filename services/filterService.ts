export interface FilterPreset {
  id: string;
  name: string;
  description: string;
  filterString: string;
}

export const FILTERS: FilterPreset[] = [
  { 
    id: 'signature', 
    name: 'Signature', 
    description: 'The classic moody low-light grey.',
    filterString: 'grayscale(100%) brightness(65%) contrast(90%)' 
  },
  { 
    id: 'noir', 
    name: 'Noir', 
    description: 'High contrast, dramatic shadows.',
    filterString: 'grayscale(100%) contrast(140%) brightness(60%)' 
  },
  { 
    id: 'titanium', 
    name: 'Titanium', 
    description: 'Cool metallic tones.',
    // Sepia + Hue Rotate 170deg gives a cool blueish steel tint
    filterString: 'grayscale(100%) sepia(20%) hue-rotate(170deg) brightness(85%) contrast(95%)' 
  },
  { 
    id: 'charcoal', 
    name: 'Charcoal', 
    description: 'Deep, dark, and matte.',
    filterString: 'grayscale(100%) brightness(50%) contrast(110%)' 
  },
  { 
    id: 'ghost', 
    name: 'Ghost', 
    description: 'Bright, faded, and ethereal.',
    filterString: 'grayscale(100%) brightness(110%) contrast(85%) opacity(90%)' 
  },
  { 
    id: 'grit', 
    name: 'Grit', 
    description: 'Sharp details and harsh grain feel.',
    filterString: 'grayscale(100%) contrast(150%) brightness(90%)' 
  }
];

/**
 * Applies a specific filter string to an image using HTML5 Canvas.
 */
export const applyFilter = async (imageSrc: string, filterString: string): Promise<string> => {
  return new Promise((resolve, reject) => {
    const img = new Image();
    img.crossOrigin = "anonymous";
    img.src = imageSrc;

    img.onload = () => {
      const canvas = document.createElement('canvas');
      const ctx = canvas.getContext('2d');

      if (!ctx) {
        reject(new Error("Could not get canvas context"));
        return;
      }

      // Set canvas dimensions to match image
      canvas.width = img.width;
      canvas.height = img.height;

      ctx.filter = filterString;
      ctx.drawImage(img, 0, 0, canvas.width, canvas.height);

      resolve(canvas.toDataURL('image/jpeg', 0.9));
    };

    img.onerror = (err) => {
      reject(err);
    };
  });
};

/**
 * Legacy alias for backward compatibility if needed, defaults to Signature.
 */
export const applyGreyFilter = (imageSrc: string) => applyFilter(imageSrc, FILTERS[0].filterString);

/**
 * Blends the original and filtered images based on intensity.
 * Used for generating the final downloadable image.
 */
export const blendImages = async (originalSrc: string, filteredSrc: string, intensity: number): Promise<string> => {
  if (intensity >= 1) return filteredSrc;
  if (intensity <= 0) return originalSrc;

  return new Promise((resolve, reject) => {
    const imgOriginal = new Image();
    const imgFiltered = new Image();
    imgOriginal.crossOrigin = "anonymous";
    imgFiltered.crossOrigin = "anonymous";

    let loadedCount = 0;
    const handleLoad = () => {
      loadedCount++;
      if (loadedCount === 2) {
        const canvas = document.createElement('canvas');
        canvas.width = imgOriginal.width;
        canvas.height = imgOriginal.height;
        const ctx = canvas.getContext('2d');
        if (!ctx) {
           reject(new Error("No context")); return;
        }

        // Draw original (base)
        ctx.drawImage(imgOriginal, 0, 0);

        // Draw filtered (overlay) with opacity
        ctx.globalAlpha = intensity;
        ctx.drawImage(imgFiltered, 0, 0);
        
        resolve(canvas.toDataURL('image/jpeg', 0.9));
      }
    };

    const handleError = (err: any) => reject(err);

    imgOriginal.onload = handleLoad;
    imgFiltered.onload = handleLoad;
    imgOriginal.onerror = handleError;
    imgFiltered.onerror = handleError;

    imgOriginal.src = originalSrc;
    imgFiltered.src = filteredSrc;
  });
};
