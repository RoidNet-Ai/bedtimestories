# What we claim, and why anyone should believe it

Written before the store listing exists, so the listing is written from this and
not the other way round. Every claim below is an answer to a complaint a
reviewer of a competing Arabic children's-story app actually made, and each one
names the review it answers. Nothing here is a claim we cannot keep by
construction.

The three sources, read on 13 December 2026, Arabic storefront (`gl=SA`, which
shows reviews; the default locale hides them):

- A. حكايات بالعربي — https://play.google.com/store/apps/details?hl=ar&id=com.belarabistories
- B. أحكيلي — https://play.google.com/store/apps/details?id=com.ahkili.ahkili&hl=ar&gl=SA
- C. قصص صغيرة — https://play.google.com/store/apps/details?id=com.diveomedia.little.stories.bedtime.books.kids&hl=ar&gl=SA

## 1. No ads

A's three-star review (August 2020, 33 people found it helpful) lists three
complaints and one of them is that the ads are very annoying. B's listing sells
itself on having no annoying ads. C's five-star review praises the app for
having no ads *and no AI* in the same sentence, which is the strongest version
of this: a parent noticing their absence and thanking the app for it.

We have no advertising SDK at all. This is not a promise in a policy document;
it is a fact about the binary, and it is checked. The merged release manifest of
both apps carries no ad network, and the dependency graph shows none, so the
claim survives an audit rather than resting on our word.

## 2. It works with no network

A's same review: the stories have to be downloaded over the internet and do not
work offline. That is the complaint of a parent on a car journey or on a plane,
which is exactly where a bedtime story gets used away from home.

The twenty shortest stories ship inside the app, so a parent has a real library
before anything is downloaded and the first bedtime after installing works with
no network at all. The rest are one tap away in the library's download-everything
button, and every story has its downloadable clip on the narration host. What we
must not claim is that the whole library ships in the artifact: it does not, and
a parent who never opens the app with a network has the twenty, not the sixty.

## 3. One purchase, not a shelf of locked stories

A's review: not all the stories are free, many are paid. C's most-helpful review
(56 people): "all of them you have to buy except four". That is the complaint
about a paywall's *shape* — a free sample of four, then a wall — not about
paying at all.

Ours is thirteen free stories out of forty-three, chosen as a real set rather
than leftovers, and one purchase that opens the rest. No credits, no per-story
tickets, no subscription that expires while a child is attached to a story. The
free set is large enough to judge the app by and the paid set is bought once.

## 4. Stories a child can be read again, and enough of them

C's other helpful review (18 people): the stories are few and could be more. We
have forty-eight, each with narration, and the shelf states the length of the
clip that actually plays rather than the band it was written to.

## 5. The one complaint every competitor has: the audio needs a connection

Three separate listings, three separate users, the same failure:

- قصص الأنبياء (`com.mohameedsalah.childstoryweb`), one star, 11 July 2026: the
  narration is AI-voiced with wrong pronunciation, "it does not work except with
  the internet", and browsing is hard for a child.
- نوري (`co.noory.books`), one star, 23 November 2026: a hundred stories
  downloaded for a flight, then a sign-out and a new device, and every download
  and every place in every book was gone. The developer's reply confirms
  downloads and reading position are device-bound.
- Booktime (`org.booktime`, Hindawi, 15.4k reviews), 12 December 2026: the
  microphone and audio should work with no connection, "in any place".

So the answer is two things, not one claim: the twenty shortest stories ship
inside the app, and one button in the library downloads the rest with visible
progress and a mark on every story that is ready. A parent prepares the device
before travelling instead of finding the gap at 30,000 feet.

## What we do not claim

- **Personalisation, or the child as the hero.** B is built on it, with eighteen
  screenshots of AI stories where the child is the star, and it has 3.8 stars
  from fifteen reviews. The visible ones are an install failure, "nice reading",
  and "nais". The feature is real in the listing and unproven in the reviews, so
  it is not a claim for us and not a direction to build toward on this evidence.
- **Any rating, any review, any user count.** We have no listing. The day one
  exists, our own one-star reviews become the honest input to this loop and the
  borrowing stops.
- **Anything about a child's development, sleep, or health.** A story is a
  story. The app makes no claim about what reading one does to a child.

## The line the listing leads with

No ads. Twenty stories play with no network before anything is downloaded, and
one button in the library prepares the rest for a flight. One purchase. Thirty-
one stories free, forty-eight in all, in Arabic with large type for reading
aloud.

Each sentence above is the answer to a complaint in the sources named at the top
of this file. That is the difference between a claim and a slogan, and it is why
this file exists before the listing does.
