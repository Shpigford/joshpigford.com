import { useState } from 'react'

export interface ArtMediaProps {
  name: string
  imageUrl: string | null
  thumbnailUrl: string | null
  animationUrl: string | null
}

export default function ArtMedia({ art, grid = false }: { art: ArtMediaProps; grid?: boolean }) {
  const { name, imageUrl, thumbnailUrl, animationUrl } = art
  const [failed, setFailed] = useState(0)
  const images = grid ? [thumbnailUrl, imageUrl] : [imageUrl, thumbnailUrl]
  const src = [animationUrl, ...images].filter(Boolean)[failed]
  const className = grid
    ? 'w-full aspect-square object-cover rounded-lg shadow-md hover:shadow-xl transition-shadow my-2'
    : 'w-full rounded-lg shadow-xl'

  if (!src) {
    return (
      <div className="w-full aspect-square bg-gray-800 rounded-lg flex items-center justify-center">
        <span className="text-white">No image available</span>
      </div>
    )
  }

  if (src === animationUrl) {
    return (
      <video
        src={src}
        poster={imageUrl ?? undefined}
        controls={!grid}
        autoPlay
        loop
        muted
        playsInline
        className={className}
        onError={() => setFailed(failed + 1)}
      />
    )
  }

  return (
    <img
      src={src}
      alt={name}
      loading={grid ? 'lazy' : 'eager'}
      className={className}
      onError={() => setFailed(failed + 1)}
    />
  )
}
