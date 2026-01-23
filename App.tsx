import React, { useState, useEffect, useRef } from 'react';
import { Download, Loader2, Sparkles, Upload } from 'lucide-react';
import { applyFilter, blendImages, FILTERS, FilterPreset } from './services/filterService';
import Dropzone from './components/Dropzone';
import ComparisonSlider from './components/ComparisonSlider';
import { ImageState } from './types';

// Placeholder images for initial demo state
const DEMO_IMAGE_URL = "https://images.unsplash.com/photo-1494548162494-384bba4ab999?q=80&w=2960&auto=format&fit=crop";

const App: React.FC = () => {
  const [imageState, setImageState] = useState<ImageState>({
    original: null,
    filtered: null,
    fileName: 'processed-image.png'
  });
  const [intensity, setIntensity] = useState(1);
  const [activeFilterId, setActiveFilterId] = useState<string>(FILTERS[0].id);
  const [isProcessing, setIsProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const headerInputRef = useRef<HTMLInputElement>(null);

  // Helper to process image with current or specific filter
  const processImage = async (imgUrl: string, filterId: string) => {
    setIsProcessing(true);
    try {
      const filter = FILTERS.find(f => f.id === filterId) || FILTERS[0];
      const filteredUrl = await applyFilter(imgUrl, filter.filterString);
      return filteredUrl;
    } catch (err) {
      console.error(err);
      throw err;
    } finally {
      setIsProcessing(false);
    }
  };

  // Load demo image on mount
  useEffect(() => {
    const loadDemo = async () => {
      try {
        const filtered = await processImage(DEMO_IMAGE_URL, activeFilterId);
        setImageState({
          original: DEMO_IMAGE_URL,
          filtered,
          fileName: 'demo_fashionable.jpg'
        });
      } catch (err) {
        console.error("Failed to load demo:", err);
      }
    };
    loadDemo();
  }, []);

  const handleImageUpload = async (file: File) => {
    setError(null);
    setIntensity(1); // Reset intensity on new image
    try {
      const originalUrl = URL.createObjectURL(file);
      const filteredUrl = await processImage(originalUrl, activeFilterId);
      
      setImageState({
        original: originalUrl,
        filtered: filteredUrl,
        fileName: file.name
      });
    } catch (err) {
      setError("Failed to process image. Please try another file.");
    }
  };

  const handleFilterChange = async (filterId: string) => {
    if (!imageState.original || filterId === activeFilterId) return;
    
    setActiveFilterId(filterId);
    try {
      const filteredUrl = await processImage(imageState.original, filterId);
      setImageState(prev => ({ ...prev, filtered: filteredUrl }));
    } catch (err) {
      setError("Failed to apply filter.");
    }
  };

  const onHeaderUploadClick = () => {
    headerInputRef.current?.click();
  };

  const onHeaderFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files && e.target.files.length > 0) {
      handleImageUpload(e.target.files[0]);
    }
  };

  const handleDownload = async () => {
    if (!imageState.filtered || !imageState.original) return;
    
    let downloadUrl = imageState.filtered;

    if (intensity < 1) {
      try {
        downloadUrl = await blendImages(imageState.original, imageState.filtered, intensity);
      } catch (e) {
        console.error("Error blending images for download", e);
        return;
      }
    }
    
    const link = document.createElement('a');
    link.href = downloadUrl;
    link.download = `fashionable-${imageState.fileName}`;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);
  };

  return (
    <div className="min-h-screen bg-neutral-950 text-neutral-100 font-sans selection:bg-neutral-700 selection:text-white">
      {/* Header */}
      <header className="border-b border-neutral-800 bg-neutral-950/80 backdrop-blur-md sticky top-0 z-50">
        <div className="max-w-7xl mx-auto px-4 h-16 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <Sparkles size={20} className="text-neutral-400" />
            <h1 className="text-xl font-semibold tracking-tight hidden md:block">Be a Fashionable Man in One Click</h1>
            <h1 className="text-xl font-semibold tracking-tight md:hidden">Fashionable Man</h1>
          </div>
          
          <div className="flex items-center gap-4">
             <input 
               type="file" 
               ref={headerInputRef} 
               className="hidden" 
               accept="image/*"
               onChange={onHeaderFileChange}
             />
             <button 
               onClick={onHeaderUploadClick}
               className="text-sm font-medium bg-neutral-800 hover:bg-neutral-700 text-white px-4 py-2 rounded-md transition-colors flex items-center gap-2"
             >
               <Upload size={16} /> Upload Image
             </button>
          </div>
        </div>
      </header>

      {/* Main Content */}
      <main className="max-w-7xl mx-auto px-4 py-12 flex flex-col items-center">
        
        <div className="w-full mb-8 text-center">
          <h2 className="text-3xl md:text-4xl font-bold mb-4 bg-gradient-to-br from-white to-neutral-500 bg-clip-text text-transparent">
            Be a Fashionable Man in One Click
          </h2>
          <p className="text-neutral-400 max-w-lg mx-auto">
            Upload your photo and instantly apply our curated collection of moody, high-fashion aesthetics.
          </p>
        </div>

        {error && (
          <div className="w-full max-w-2xl mb-6 p-4 bg-red-900/20 border border-red-900/50 rounded-lg text-red-200 text-center">
            {error}
          </div>
        )}

        <div className="w-full transition-all duration-500 ease-in-out">
          {!imageState.original ? (
            <div className="animate-fade-in">
              {isProcessing ? (
                 <div className="h-64 flex flex-col items-center justify-center gap-4 text-neutral-500 border-2 border-dashed border-neutral-800 rounded-xl">
                   <Loader2 size={48} className="animate-spin text-white" />
                   <p>Processing demo...</p>
                 </div>
              ) : (
                <Dropzone onImageUpload={handleImageUpload} />
              )}
            </div>
          ) : (
            <div className="flex flex-col items-center gap-8 animate-fade-in w-full">
              {imageState.filtered && (
                <div className="w-full flex flex-col items-center gap-6">
                  
                  {/* Slider Wrapper with loading overlay */}
                  <div className="relative w-full max-w-5xl">
                    <ComparisonSlider 
                      beforeImage={imageState.original} 
                      afterImage={imageState.filtered}
                      intensity={intensity} 
                    />
                    {isProcessing && (
                      <div className="absolute inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm rounded-lg">
                        <Loader2 size={48} className="animate-spin text-white" />
                      </div>
                    )}
                  </div>

                  {/* Intensity Control */}
                  <div className="w-full max-w-lg mx-auto bg-neutral-900/50 p-6 rounded-xl border border-neutral-800">
                    <div className="flex justify-between items-center mb-2">
                      <label htmlFor="intensity" className="text-sm font-medium text-neutral-300">
                        Filter Intensity
                      </label>
                      <span className="text-sm text-neutral-400 font-mono">
                        {Math.round(intensity * 100)}%
                      </span>
                    </div>
                    <input
                      id="intensity"
                      type="range"
                      min="0"
                      max="1"
                      step="0.01"
                      value={intensity}
                      onChange={(e) => setIntensity(parseFloat(e.target.value))}
                      className="w-full h-2 bg-neutral-700 rounded-lg appearance-none cursor-pointer accent-white hover:accent-neutral-200"
                    />
                  </div>

                  {/* Filter Selection Grid */}
                  <div className="w-full max-w-4xl mx-auto">
                    <p className="text-sm text-neutral-500 mb-3 ml-1 font-medium">Select Aesthetic</p>
                    <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-6 gap-3">
                      {FILTERS.map((filter) => (
                        <button
                          key={filter.id}
                          onClick={() => handleFilterChange(filter.id)}
                          disabled={isProcessing}
                          className={`
                            flex flex-col items-center justify-center p-3 rounded-lg border transition-all duration-200
                            ${activeFilterId === filter.id 
                              ? 'bg-neutral-800 border-white text-white shadow-[0_0_15px_rgba(255,255,255,0.1)]' 
                              : 'bg-neutral-900/50 border-neutral-800 text-neutral-400 hover:border-neutral-600 hover:bg-neutral-800'}
                          `}
                        >
                          <span className="text-sm font-semibold">{filter.name}</span>
                        </button>
                      ))}
                    </div>
                  </div>
                </div>
              )}
              
              <button
                onClick={handleDownload}
                disabled={isProcessing}
                className="group relative inline-flex items-center justify-center px-8 py-4 font-semibold text-white transition-all duration-200 bg-white text-black rounded-full hover:bg-neutral-200 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-white focus:ring-offset-neutral-900 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                <span className="mr-2">
                    <Download className="w-5 h-5 transition-transform group-hover:-translate-y-1" />
                </span>
                {isProcessing ? 'Processing...' : 'Save Fashionable Image'}
              </button>
            </div>
          )}
        </div>
      </main>

      {/* Footer */}
      <footer className="w-full border-t border-neutral-900 mt-auto py-8 text-center text-neutral-600 text-sm">
        <p>&copy; {new Date().getFullYear()} Fashionable Man. All rights reserved.</p>
      </footer>
    </div>
  );
};

export default App;
