import React, { useState, useRef, useEffect, useCallback } from 'react';
import { ArrowLeftRight } from 'lucide-react';

interface ComparisonSliderProps {
  beforeImage: string;
  afterImage: string;
  intensity: number;
}

const ComparisonSlider: React.FC<ComparisonSliderProps> = ({ beforeImage, afterImage, intensity }) => {
  const [sliderPosition, setSliderPosition] = useState(50); // Initial position %
  const [isResizing, setIsResizing] = useState(false);
  const containerRef = useRef<HTMLDivElement>(null);

  const handleMouseDown = useCallback(() => setIsResizing(true), []);
  const handleMouseUp = useCallback(() => setIsResizing(false), []);
  
  const handleMove = useCallback((clientX: number) => {
    if (!containerRef.current) return;
    
    const rect = containerRef.current.getBoundingClientRect();
    const x = Math.max(0, Math.min(clientX - rect.left, rect.width));
    const percentage = (x / rect.width) * 100;
    
    setSliderPosition(percentage);
  }, []);

  const handleMouseMove = useCallback((e: MouseEvent) => {
    if (!isResizing) return;
    handleMove(e.clientX);
  }, [isResizing, handleMove]);

  const handleTouchMove = useCallback((e: TouchEvent) => {
    if (!isResizing) return;
    handleMove(e.touches[0].clientX);
  }, [isResizing, handleMove]);

  useEffect(() => {
    if (isResizing) {
      window.addEventListener('mousemove', handleMouseMove);
      window.addEventListener('mouseup', handleMouseUp);
      window.addEventListener('touchmove', handleTouchMove);
      window.addEventListener('touchend', handleMouseUp);
    }
    return () => {
      window.removeEventListener('mousemove', handleMouseMove);
      window.removeEventListener('mouseup', handleMouseUp);
      window.removeEventListener('touchmove', handleTouchMove);
      window.removeEventListener('touchend', handleMouseUp);
    };
  }, [isResizing, handleMouseMove, handleMouseUp, handleTouchMove]);

  return (
    <div className="w-full select-none max-w-5xl mx-auto">
      <div 
        ref={containerRef}
        className="relative w-full aspect-[4/5] md:aspect-[16/9] lg:aspect-[3/2] max-h-[70vh] bg-neutral-900 rounded-lg overflow-hidden border border-neutral-800 shadow-2xl"
        onMouseDown={handleMouseDown}
        onTouchStart={handleMouseDown}
      >
        {/* AFTER Image Area (Right side initially, Background Layer) */}
        {/* To support intensity/opacity, we stack Original + Filtered(opacity) here */}
        
        {/* Layer 1: Base Original (always visible in background, provides the pixels when filtered is transparent) */}
        <img
          src={beforeImage}
          alt="Original Base"
          className="absolute inset-0 w-full h-full object-cover select-none pointer-events-none"
        />

        {/* Layer 2: Filtered Image (Overlaid with opacity controlled by intensity) */}
        <img
          src={afterImage}
          alt="Filtered Overlay"
          className="absolute inset-0 w-full h-full object-cover select-none pointer-events-none"
          style={{ opacity: intensity }}
        />
        
        {/* Label for AFTER */}
        <div className="absolute top-4 right-4 bg-black/50 backdrop-blur-md text-white text-xs font-bold px-2 py-1 rounded border border-white/10 z-10 pointer-events-none">
          AFTER
        </div>

        {/* BEFORE Image Area (Left side, Clipped Foreground) */}
        <div 
          className="absolute inset-0 h-full overflow-hidden select-none pointer-events-none border-r border-white/20 z-20"
          style={{ width: `${sliderPosition}%` }}
        >
          {/* Layer 3: Original Image (Pure, no filter) */}
          <img
            src={beforeImage}
            alt="Before Filter"
            className="absolute inset-0 w-full max-w-none h-full object-cover"
            style={{ width: containerRef.current ? `${containerRef.current.clientWidth}px` : '100%' }}
          />
           <div className="absolute top-4 left-4 bg-black/50 backdrop-blur-md text-white text-xs font-bold px-2 py-1 rounded border border-white/10 z-10">
            BEFORE
          </div>
        </div>

        {/* Slider Handle */}
        <div
          className="absolute top-0 bottom-0 w-1 bg-white cursor-ew-resize z-30 shadow-[0_0_10px_rgba(0,0,0,0.5)] flex items-center justify-center group"
          style={{ left: `${sliderPosition}%` }}
        >
          <div className="w-8 h-8 rounded-full bg-white flex items-center justify-center shadow-lg transform transition-transform group-hover:scale-110">
            <ArrowLeftRight size={16} className="text-neutral-900" />
          </div>
        </div>
      </div>
      
      <p className="text-center text-neutral-500 text-sm mt-4">
        Drag vertical slider to compare • Left: Original • Right: Filtered
      </p>
    </div>
  );
};

export default ComparisonSlider;
