# MULTIMEDIA SYSTEMS FINAL DOCUMENTATION

| Item | Detail |
|---|---|
| Project Title | Valco Cafe |
| Course | ____________________ |
| Subject | ____________________ |
| Group Members | ____________________ |
| Instructor | ____________________ |
| Submission Date | ____________________ |

---

## Table of Contents

- [Introduction](#introduction)
- [I. Phase 1: Architectural Foundation](#i-phase-1-architectural-foundation)
  - [1.1 Comprehensive Sitemap](#11-comprehensive-sitemap)
  - [1.2 User Journey Map](#12-user-journey-map)
- [II. Phase 2: Design Fidelity & Interactivity](#ii-phase-2-design-fidelity--interactivity)
  - [2.1 High-Fidelity Mockups](#21-high-fidelity-mockups)
  - [2.2 Interactive Prototype](#22-interactive-prototype)
  - [2.3 Live Web Application](#23-live-web-application)
- [III. Phase 3: Technical Multimedia Strategy](#iii-phase-3-technical-multimedia-strategy)
  - [3.1 Optimization & Formats](#31-optimization--formats)
  - [3.2 Metadata & Findability](#32-metadata--findability)
  - [3.3 Content Delivery Strategy](#33-content-delivery-strategy)
- [Conclusion](#conclusion)
- [References](#references)

## Introduction

Valco Cafe is a Flutter-based web and mobile frontend that presents a branded cafe ordering experience backed by a Laravel API. In the current workspace, the root Flutter application is the actively wired web-facing interface, with named routes for the public homepage, login, customer account, cart, cashier workspace, barista board, delivery workspace, and admin panel. The application is not a generic starter template; it is a role-based production-style interface that combines marketing content, order discovery, account management, operational dashboards, and multimedia feedback mechanisms.

Multimedia systems principles are visible throughout the implementation. The homepage uses a looping hero video to establish atmosphere, menu cards use remote imagery to support product discovery, the account area uses profile imagery and dynamic content panels, the barista board uses audio alerts for live order flow, and the admin settings area manages both story imagery and notification sound assets. The result is a frontend that depends on coordinated delivery of video, images, audio, animation, and responsive layout behavior rather than static text alone.

The project also shows how optimization and user experience intersect. The code uses asynchronous loading for remote content, role-aware navigation, local fallbacks for missing media, responsive breakpoints for different devices, and browser-specific implementations for media playback. At the same time, the repository also reveals several gaps that matter in a multimedia systems submission: there is no public gallery route, no map embedding, no explicit SEO hardening, and no explicit semantic alt-text layer on image widgets. Those omissions are documented here as current limitations rather than assumed features.

```dart
routes: {
  '/': (_) => HomeScreen(...),
  '/login': (_) => LoginScreen(...),
  '/account': (_) => AccountScreen(...),
  '/cart': (_) => CartScreen(...),
  '/cashier': (_) => CashierShellScreen(...),
  '/barista': (_) => BaristaShellScreen(...),
  '/delivery': (_) => DeliveryShellScreen(...),
  '/admin': (_) => AdminShellScreen(...),
},
```

This document focuses on the root Flutter app under `lib/`, `assets/`, and `web/`, because that is the currently active web application in this workspace.

## I. Phase 1: Architectural Foundation

### 1.1 Comprehensive Sitemap

The information architecture is organized around a public marketing layer, authenticated customer services, and four role-specific operational workspaces. The public homepage is the entry point. From there, users can enter login, cart, or account flows, while staff and admins are routed into dedicated shells based on the authenticated role stored in `AuthController`.

The public side is intentionally section-based rather than route-heavy. The homepage uses scroll anchors for best sellers, about content, ordering guidance, and footer content. This reduces route switching for discovery tasks and keeps the multimedia experience continuous. In contrast, operational spaces use route-based shells because their tasks are stateful and dense.

#### Sitemap Diagram

```mermaid
flowchart TD
  A[/ / HomeScreen/] --> B[/login / LoginScreen/]
  A --> C[/cart / CartScreen/]
  A --> D[/account / AccountScreen/]
  B --> D
  B --> E[/admin / AdminShellScreen/]
  B --> F[/cashier / CashierShellScreen/]
  B --> G[/barista / BaristaShellScreen/]
  B --> H[/delivery / DeliveryShellScreen/]

  A --> A1[Hero section with looping video]
  A --> A2[Best sellers menu cards]
  A --> A3[About / Our Story]
  A --> A4[How ordering works]
  A --> A5[Footer and closing CTA]

  D --> D1[Overview]
  D --> D2[Active Orders]
  D --> D3[Order History]
  D --> D4[Rewards]
  D --> D5[Favorites]
  D --> D6[Addresses]
  D --> D7[Reviews]
  D --> D8[Notifications]
  D --> D9[Profile & Security]
  D --> D10[Settings]
  D --> D11[Account Actions]

  F --> F1[New Order]
  F --> F2[Order Queue]
  F --> F3[Receipts]
  F --> F4[Shift Report]
  F --> F5[Profile]

  G --> G1[Order Board]
  G --> G2[Shift History]

  H --> H1[Dashboard]
  H --> H2[Orders]
  H --> H3[Profile]

  E --> E1[Dashboard]
  E --> E2[Category Management]
  E --> E3[Menu Management]
  E --> E4[Order Management]
  E --> E5[Archive]
  E --> E6[Kiosk Order Monitoring]
  E --> E7[Users Management]
  E --> E8[Reports]
  E --> E9[Settings]
```

#### Route and Multimedia Inventory

| Route / Entry | Screen or Shell | Primary Purpose | Multimedia Touchpoints | Current Status |
|---|---|---|---|---|
| `/` | `HomeScreen` | Public landing page and order discovery | Looping hero video, product imagery, story image, modal image viewer, animated navigation, scroll-based anchors | Implemented |
| `/login` | `LoginScreen` | Authentication and registration | Google sign-in, animated mode switching, OTP dialog, blur/styled auth shell | Implemented |
| `/account` | `AccountScreen` | Customer dashboard and self-service | Profile photo, dynamic cards, dialogs, state transitions, receipt printing | Implemented |
| `/cart` | `CartScreen` | Cart review and checkout | Item thumbnails, external checkout redirect, order type selector | Implemented |
| `/cashier` | `CashierShellScreen` | Point-of-sale and cashier operations | Card-based layouts, modal dialogs, responsive sidebar, status visuals | Implemented |
| `/barista` | `BaristaShellScreen` / `BaristaBoardScreen` | Live kitchen workflow | Audio alerts, animated order entries, live polling, timers, notifications | Implemented |
| `/delivery` | `DeliveryShellScreen` | Rider operations | Live dashboards, filters, search, refresh, order detail navigation | Implemented |
| `/admin` | `AdminShellScreen` | Administrative control center | Charts, dialogs, file uploads, image previews, sound previews | Implemented |
| Gallery endpoint | `ApiService.fetchGallery()` / `GalleryItem` | Data layer for gallery content | No public gallery route or widget currently consumes it | Not currently implemented in the application |
| Maps / embed support | None in root Flutter app | Location and map visualization | No map widget or embed exists in the current frontend | Not currently implemented in the application |

#### Architectural Analysis

The architecture is usable because it separates user intent by role:

- Public visitors stay in a lightweight homepage with direct calls to action.
- Customers move into account and cart flows only when needed.
- Cashier, barista, delivery, and admin users are isolated into specialized shells with their own navigation patterns.

This separation improves clarity and reduces accidental complexity. It also helps multimedia delivery because each workspace can prioritize its own media behavior. For example, the public homepage prioritizes mood and product presentation, while the barista board prioritizes audio cues and the admin panel prioritizes media governance.

The implementation also shows a clean routing strategy. `MaterialApp` uses named routes, and `AuthController` determines the post-login destination based on role. That means navigation is not hardcoded to a single user type; the same auth layer supports customers, cashiers, baristas, delivery riders, and admins.

#### Evidence of Multimedia Locations

- Hero video: public homepage.
- Product imagery: best seller cards and detail modal.
- Story image: about section and admin-managed homepage preview.
- Audio cues: barista board and admin notification sound preview.
- Animations: login transitions, homepage nav container changes, account section switching, barista order entry highlights, cashier and admin panel motion states.
- Modal viewers: menu item detail dialog, authentication dialogs, admin dialogs.
- Charts and dashboards: admin reports and analytics views.

### 1.2 User Journey Map

The primary multimedia-rich feature in this application is the public homepage discovery flow. It combines a cinematic looping video backdrop, product cards with remote images, and a detail modal that lets the user inspect a menu item before adding it to the cart.

This is the strongest end-to-end multimedia journey because it connects branding, visual persuasion, and conversion. The user sees the cafe atmosphere first, then the food and drink imagery, then an interactive purchase decision point.

#### User Flow Diagram

```mermaid
flowchart LR
  A[Open homepage] --> B[Watch looping hero video]
  B --> C[Read brand message and CTA]
  C --> D[Scroll to best sellers]
  D --> E[Browse product cards with images]
  E --> F[Open item detail modal]
  F --> G[Review name, price, description]
  G --> H[Add item to cart]
  H --> I[Open cart page]
  I --> J{Authenticated?}
  J -- Yes --> K[Checkout]
  J -- No --> L[Redirect to login]
  L --> M[Sign in or register]
  M --> I
  K --> N[External PayMongo checkout if required]
  K --> O[Order confirmation]
```

#### End-to-End Journey

1. The user lands on the homepage and is immediately presented with a muted autoplay hero video.
2. The header and hero copy communicate the brand and ordering intent.
3. The user scrolls to the best sellers area, where remotely sourced product images are shown in a card layout.
4. A card tap opens a modal with a larger image, category label, price, description, and add-to-cart action.
5. The cart screen lets the user change quantity, select fulfillment type, and choose payment method.
6. If the user is not signed in, the app redirects to login and preserves the cart checkout intent.
7. If external checkout is required, the app launches the payment URL in the same web session.

#### UX Analysis

The journey is well aligned with multimedia systems principles because it uses media to reduce cognitive friction:

- The hero video sets context before the user reads copy.
- Product imagery supports recognition over recall.
- The modal expands content without forcing a page transition.
- The cart and auth redirects preserve task continuity.

The flow is also conversion-oriented. Users are not forced into an account wall before they can see the offer. That matters because multimedia content is most effective when it reduces uncertainty rather than creating it.

#### UX Pain Points

| Pain Point | Evidence in Codebase | Impact | Proposed Improvement |
|---|---|---|---|
| Hero video is large | `valcorecord.mp4` is a 24.7 MB asset | Can increase initial load time on slower connections | Encode additional bitrates or a lighter poster-first strategy |
| No explicit alt-text on image widgets | `Image.network` and `Image.asset` are used without `semanticLabel` | Screen readers do not receive rich descriptions automatically | Add semantic labels or a consistent accessibility wrapper |
| No public gallery route | `fetchGallery()` and `GalleryItem` exist, but no public screen consumes them | Gallery content cannot be discovered by visitors | Add a gallery page or featured media section |
| No map embedding | No map widget or embed exists in the root Flutter app | Location discovery is limited to text | Add a map or store-location panel if location is important |
| Homepage has no search filter | Best sellers are browsable but not searchable | Users must scroll through visible cards | Add category chips or text search for menu discovery |
| SEO metadata is still default | `web/index.html` keeps the starter description | Search visibility and social sharing quality are weak | Replace defaults with branded meta tags and Open Graph data |

## II. Phase 2: Design Fidelity & Interactivity

### 2.1 High-Fidelity Mockups

The design system is intentionally warm, dark, and premium. Rather than using a generic light UI, the app uses a coffeehouse aesthetic based on deep brown surfaces, gold accents, soft gradients, and serif display typography. This direction is consistent across the homepage, auth flow, account screens, and operational workspaces, even though each role receives its own tone.

#### Visual System Analysis

| Design Aspect | Actual Implementation | Effect on UX |
|---|---|---|
| Typography | `AppTheme` defines bold display and body text; the homepage uses serif display styling, and the barista board uses `GoogleFonts` families | Creates a branded hierarchy instead of a default Flutter look |
| Color palette | Gold, cream, brown, and near-black surfaces dominate the UI | Reinforces cafe identity and improves contrast for key calls to action |
| Spacing | Large section padding, rounded cards, and generous internal gutters | Makes dense information feel readable and premium |
| Visual hierarchy | Hero copy, product cards, and section headings are clearly separated | Supports scanning and reduces ambiguity |
| Branding consistency | Logo, gold accents, and dark surfaces repeat throughout the app | The experience feels cohesive across public and admin surfaces |
| Responsiveness | Breakpoints adapt layouts for mobile, tablet, and desktop | The interface scales across phone and web viewport sizes |
| UI components | Cards, pills, modal dialogs, animated containers, and tooltips | Encourages interaction while keeping the interface structured |

#### Design Intent

The likely Figma intention, based on the coded frontend, is a cinematic hospitality brand rather than a generic ecommerce interface. The homepage hero is treated almost like a landing page for a premium cafe, while the menu cards act as conversion surfaces. Operational screens, by contrast, become functional dashboards with the same brand palette but more compact density.

The app also mixes modern system patterns with purposeful styling:

- Material 3 is enabled in the global theme.
- The button themes use strong rounding and bold emphasis.
- The homepage backdrop relies on layered gradients and glow effects.
- Operational screens use separate palettes to preserve role clarity.

#### Screenshot Placeholders

![Homepage Screenshot](./screenshots/homepage.png)
*Figure 1. Homepage hero and best sellers preview.*

![Login Screenshot](./screenshots/login.png)
*Figure 2. Authentication screen with sign-in and sign-up modes.*

![Admin Settings Screenshot](./screenshots/admin-settings.png)
*Figure 3. Admin multimedia settings and homepage preview panel.*

### 2.2 Interactive Prototype

The coded application behaves like a working high-fidelity prototype rather than a static mockup. Interaction is not limited to navigation; it includes hover states, animated transitions, modal overlays, live polling, and audio cue management.

#### Interactive Behaviors Present in the Code

- The homepage navigation bar changes appearance as the user scrolls.
- Section links scroll smoothly to anchored content using `Scrollable.ensureVisible`.
- Best seller cards open a modal dialog with larger imagery and richer metadata.
- The login screen switches between sign-in and sign-up modes with animated panel behavior.
- Password visibility toggles and OTP dialogs support a more complete auth experience.
- The account screen switches sections with `AnimatedSwitcher`.
- Barista order entries animate into view and new orders trigger audible alerts.
- Delivery and cashier screens use refresh patterns, tooltips, and responsive sidebars.
- Admin dialogs support destructive confirmation, item editing, image uploads, and sound preview.

#### Multimedia Playback Interactions

The hero video is not embedded as a passive background image. It is treated as a real playback element:

- Web builds register a browser video element through `HtmlElementView`.
- Native and non-web builds use `video_player` with an asset controller.
- The video loops, autoplays, and stays muted to satisfy browser autoplay constraints.
- If video initialization fails, the UI falls back to a static logo image.

That fallback behavior is good practice for multimedia systems because it keeps the page functional even when media decoding fails.

#### Placeholder Sections

**Figma Prototype Link:** ____________________

**Prototype Screenshots:**  
![Prototype Screenshot 1](./screenshots/prototype-1.png)  
![Prototype Screenshot 2](./screenshots/prototype-2.png)

### 2.3 Live Web Application

The project is configured as a Flutter web app, but the repository does not include a dedicated hosting configuration such as Vercel, Netlify, Firebase Hosting, or GitHub Pages. Because of that, the deployment platform is not explicitly defined in the codebase.

What is clearly present is a development-oriented web configuration:

- `web/index.html` includes Flutter bootstrap loading.
- `web/manifest.json` defines the PWA shell.
- The app uses `http://127.0.0.1:8000/api` on web and the PC's LAN API address on Android by default.
- Use `VALCO_API_BASE_URL` to override the host, or set `VALCO_USE_USB_REVERSE=true` when you want Android debug builds to use `adb reverse`.
- Google Sign-In metadata is embedded in the web page header.

#### Live Web App Analysis

| Item | Status |
|---|---|
| Frontend framework | Flutter |
| Web build support | Implemented |
| Responsive behavior | Implemented |
| Production hosting config | Not currently implemented in the application |
| CDN or cloud media pipeline | Not currently implemented in the application |
| Live website URL | ____________________ |

The implementation is production-minded in several respects: role routing is protected, media has fallbacks, and the screens adapt to different viewport widths. However, the repository still looks like a development deployment from a web-platform perspective because the manifest and meta tags remain at starter defaults and there is no explicit hosting target.

## III. Phase 3: Technical Multimedia Strategy

### 3.1 Optimization & Formats

The project uses a limited but meaningful set of media formats, and each format maps to a concrete purpose.

#### Media Format Table

| Media Type | Actual Format | Where It Appears | Optimization Strategy in Code | Performance Purpose |
|---|---|---|---|---|
| Hero video | MP4 | Homepage hero background | Separate web and non-web playback implementations, muted autoplay, loop, preload, fallback image | Creates a cinematic introduction while preserving compatibility |
| Brand image | PNG | Logo and fallback imagery | Local asset bundling and error fallback usage | Provides stable branding and offline fallback |
| Menu images | Network image URLs resolved from API data | Best seller cards, detail modal, account views, cashier and delivery views | Uses `Image.network` with `webHtmlElementStrategy: prefer` and local fallback widgets | Keeps the catalog dynamic and shifts storage outside the bundle |
| Story image | JPG, JPEG, PNG, or WEBP via admin upload; network URL at runtime | About section and admin preview | File-size limit of 5 MB, preview pipeline, local fallback image | Supports flexible brand storytelling with controlled upload cost |
| Barista alert sounds | WAV presets (`bell`, `chime`, `alert`) | Live order board | Local asset playback with `audioplayers` | Provides low-latency audible feedback |
| Custom alert sound | MP3 upload | Admin sound settings and barista playback | Upload validation, 2 MB limit, URL fallback to preset sounds | Enables configurable sonic branding |
| Declared order sound asset | MP3 | `assets/sounds/new_order.mp3` | Present in `pubspec.yaml`, but the file is 0 bytes and not used by the live playback flow | This feature is not currently implemented in the application |

#### Optimization Notes

- Lazy loading is not explicitly implemented with a dedicated lazy-image or infinite media loader package. Some media appears only when the corresponding widget is built, but that is normal widget-tree behavior rather than a specialized lazy-loading system.
- Compression is partly addressed by format choice and by upload limits, but there is no custom transcoding pipeline in the repository.
- Responsive media is handled by layout breakpoints and by different code paths for web versus native video playback.
- Asset management is disciplined at the declarative level: all shipped assets are listed in `pubspec.yaml`.
- Browser compatibility is improved by using `HtmlElementView` for web video and `webHtmlElementStrategy` for network images.

#### Performance Strategy Analysis

The multimedia strategy is pragmatic rather than overengineered:

- The hero video gives the app identity, but it is muted and looped to avoid blocking interaction.
- The homepage loads menu and story content asynchronously, so the UI does not wait for every API response before rendering.
- The account screen fetches multiple data sources in parallel using `Future.wait`, which reduces waiting time for data-heavy sections.
- The barista board avoids silent failure by falling back to preset sounds if custom audio cannot be loaded.
- The admin panel lets staff preview media before saving it, which prevents wasted round trips and bad uploads.

### 3.2 Metadata & Findability

Findability in this application comes from both data structure and visual hierarchy. Public users discover content through sections and cards; authenticated users discover operational content through dashboards and tabs; admins discover media settings through a dedicated settings workspace.

#### Metadata and Discovery Table

| Area | What Exists | What It Means for Findability |
|---|---|---|
| Semantic HTML metadata | Only basic starter metadata in `web/index.html` | Search and social discovery are weak because title and description remain generic |
| Alt text / accessibility labels | `OurStoryContent` stores `imageAltText`, but image widgets do not currently map it to semantic labels | The data model supports accessibility, but the UI does not fully expose it |
| Naming conventions | Media assets and API fields are named clearly (`valcorecord.mp4`, `image_alt_text`, `notification_sound_preset`) | Easier to maintain and reason about |
| Category labels | Product cards show category names and price | Helps users identify items quickly without opening detail dialogs |
| Search functionality | Search exists in operational areas such as delivery and account, not in the public homepage | Public multimedia discovery is limited to browsing and section navigation |
| SEO structure | No Open Graph, canonical, or branded description tags are present | This feature is not currently implemented in the application |

#### Accessibility and Discoverability Analysis

The strongest accessibility-related decision is the existence of structured content in the data model. For example, the story image has an explicit alt-text field in both the frontend model and the admin form. That is the correct architectural place to store accessibility metadata.

The weakest point is the UI layer. The app does not consistently pass that metadata into `Image` semantics, and there is no visible `Semantics` wrapper pattern around images or media. In practical terms, that means the application is media-rich but not yet fully media-accessible.

From a discovery standpoint, the application is usable, but not search-centric:

- Public discovery is scroll-based.
- Operational discovery is tab-based and filter-based.
- There is no dedicated public gallery search or tag cloud.
- There is no media sitemap in the HTML metadata.

### 3.3 Content Delivery Strategy

The application uses a hybrid delivery model:

- Static media is bundled into the Flutter app and the web build.
- Dynamic media is served from the API and backend storage.
- External services handle Google Sign-In and, when required, PayMongo checkout.

#### Delivery Strategy Table

| Delivery Mode | Actual Implementation | Scalability | Reliability | Notes |
|---|---|---|---|---|
| Local bundled assets | `assets/images/valcologo.png`, `assets/videos/valcorecord.mp4`, WAV alert sounds | Good for stable branding assets | High, because assets ship with the app | Best for fallback and core identity media |
| Web-public video path | `web/videos/valcorecord.mp4` | Good for Flutter web builds | High if the file is deployed with the web bundle | The web hero uses this path through `HtmlElementView` |
| Backend-served images | `Image.network` resolved from API storage URLs | Scales better than bundling all images in the frontend | Depends on API availability and storage uptime | Used for menu items and story images |
| Uploaded admin media | Story image and custom sound uploads | Flexible and user-driven | Depends on upload validation and server storage | Admin can replace brand media without code changes |
| External auth/payment services | Google Sign-In and PayMongo checkout | Offloads sensitive flows to external providers | Depends on provider uptime | The app redirects rather than embedding full external widgets |
| CDN delivery | None configured in the root repo | Not assessed | Not present | This feature is not currently implemented in the application |

#### Strategy Analysis

This delivery model is appropriate for the project scope. It keeps core branding assets local while allowing the catalog and story content to remain server-driven. That means the UI can be updated with new products or story images without rebuilding the frontend.

The same pattern also supports role-specific multimedia:

- The barista board can play preset sounds from local assets or custom sounds from a URL.
- The admin panel can preview a story image before saving it.
- The public homepage can refresh story content when the backend emits an update through `ApiService.ourStoryUpdates`.

#### Important Content Delivery Observation

The repository does not show any CDN configuration, image transcoding service, or streaming service. As a result, the current delivery path is direct and simple rather than globally distributed. That is acceptable for a college final project, but it should be documented as a limitation instead of being described as a scaled cloud-media architecture.

## Conclusion

Valco Cafe demonstrates a credible multimedia-aware frontend architecture. The public homepage uses video, imagery, motion, and anchored navigation to turn a cafe landing page into a guided experience. The authenticated customer area adds dynamic account data and reusable interaction patterns. The cashier, barista, delivery, and admin workspaces show that the same app can support different operational roles while preserving a consistent brand language.

From a multimedia systems perspective, the strongest qualities are:

- coordinated use of video, images, and audio cues
- responsive layout behavior across device sizes
- route and role separation for different user tasks
- fallback handling for missing or failing media
- asynchronous content loading and live refresh patterns

The main weaknesses are equally clear:

- metadata and SEO are still at starter-template quality
- explicit accessibility semantics for image media are incomplete
- there is no public gallery or map feature in the current frontend
- there is no dedicated CDN or production hosting configuration in the repository

Even with those gaps, the project already shows solid engineering judgment. It uses multimedia to improve engagement, it uses content structure to improve usability, and it uses fallback logic to preserve reliability. The next improvements should focus on formal accessibility semantics, richer public discovery tools, and production-grade deployment metadata.

## References

Flutter Team. (n.d.). *Flutter documentation*. https://docs.flutter.dev/

Google. (n.d.). *Material Design 3*. https://m3.material.io/

Pub.dev. (n.d.). *audioplayers package*. https://pub.dev/packages/audioplayers

Pub.dev. (n.d.). *flutter_riverpod package*. https://pub.dev/packages/flutter_riverpod

Pub.dev. (n.d.). *video_player package*. https://pub.dev/packages/video_player

World Wide Web Consortium. (2023). *Web Content Accessibility Guidelines (WCAG) 2.2*. https://www.w3.org/TR/WCAG22/

Krug, S. (2014). *Don't make me think, revisited: A common sense approach to web usability* (3rd ed.). New Riders.

Norman, D. A. (2013). *The design of everyday things* (Revised and expanded ed.). Basic Books.

Preece, J., Rogers, Y., & Sharp, H. (2015). *Interaction design: Beyond human-computer interaction* (4th ed.). Wiley.

Vaughan, T. (2014). *Multimedia: Making it work* (9th ed.). McGraw-Hill Education.
