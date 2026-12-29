const personSchema = {
  '@context': 'https://schema.org/',
  '@type': 'Person',
  name: 'Josh Pigford',
  url: 'https://joshpigford.com',
  image: 'https://avatar.joshpigford.com',
  sameAs: [
    'https://twitter.com/Shpigford',
    'https://x.com/Shpigford',
    'https://joshpigford.com',
    'https://github.com/Shpigford',
    'https://www.linkedin.com/in/joshpigford/',
  ],
  jobTitle: 'CEO',
}

export default function Home() {
  return (
    <>
      <div className="font-serif prose dark:prose-invert">
        <p className="text-3xl">Dabbler. Currently building...an offensive number of things.</p>
        <ul className="text-xl mt-4">
          <li>
            <a href="https://firstindex.com">FirstIndex</a> - Get named when buyers ask AI
          </li>
          <li>
            <a href="https://nurb.app">Nurb</a> - AI modeling for 3D printing
          </li>
          <li>
            <a href="https://partstash.com">Partstash</a> - A parts library for people who make things
          </li>
          <li>
            <a href="https://knockoff.co">Knockoff</a> - Amazon, without the knockoffs
          </li>
          <li>
            <a href="https://granite.co">Granite</a> - A vault that knows your documents
          </li>
          <li>
            <a href="https://keptwell.org">KeptWell</a> - Your family's medical binder, replaced
          </li>
          <li>
            <a href="https://jonesy.app">Jonesy</a> - Follow people and companies across the internet
          </li>
        </ul>
        <p className="text-2xl">
          You can find me on social media as <a href="https://x.com/Shpigford">@Shpigford</a>.
        </p>
      </div>

      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: JSON.stringify(personSchema) }}
      />
    </>
  )
}
