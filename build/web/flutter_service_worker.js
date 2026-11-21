'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"assets/AssetManifest.bin": "e99ab4898b1754a20579b381cc287ca4",
"assets/AssetManifest.bin.json": "dd83d6bef91b8548cacce7dad99f7330",
"assets/assets/char/fox-berpikir.png": "625699a84f16cdc72ce7391c64299a20",
"assets/assets/char/fox-hore.png": "ca5dc362abc1cb6411fe3b4877860fc3",
"assets/assets/char/fox-menyapa.png": "a959485d2c6c8b9f70e10bc3b03da640",
"assets/assets/char/fox-panik.png": "59b317dbd8bb23973c879a816084476d",
"assets/assets/char/fox-senang.png": "d96c5f5783a7183c601d09f3346d4d1f",
"assets/assets/char/fox-terbangjatuhfokus.png": "e308f8eb42e96ae8c0b6eaae18a95b45",
"assets/assets/char/fox-terbangjatuhsenang.png": "8fdd048cc83d75573ae8e2932d7a5102",
"assets/assets/char/fox-tunjuk.png": "b28af790a69f1342d650769b12f8ea9d",
"assets/assets/icon/app_icon.png": "a51daf6ba4f636c180388531cc3bf4e4",
"assets/assets/indikator/melodi-angka1.webp": "87faf75a61f5d0a1a3ffc49a7b237de7",
"assets/assets/indikator/melodi-angka2.webp": "c62ab5e13885006d3719f6b3cef4bae8",
"assets/assets/indikator/melodi-angka3.webp": "8193a37e419759d6536ad639c0646972",
"assets/assets/indikator/melodi-best.webp": "c9c0b7be9dbe0d545e0c890f3ed89bc0",
"assets/assets/indikator/melodi-bolabiru.webp": "eab741ad5c5edc032475dc7cd69e1f43",
"assets/assets/indikator/melodi-bolahijau.webp": "40544de4ad44fdc838a0301472188574",
"assets/assets/indikator/melodi-bolakuning.webp": "8dd2f920c0009155ad2dd98cf95d7325",
"assets/assets/indikator/melodi-bolamerah.webp": "1a6706594c5c9c98e1e872555939d1c3",
"assets/assets/indikator/melodi-break.webp": "85f39db970a1368614a6d9c948d3fcf0",
"assets/assets/indikator/melodi-combo.webp": "70b84531e4ce0e70bcb61185589034b4",
"assets/assets/indikator/melodi-garismelodi.webp": "e22133dd9d5b08ffa631c5ad9e5f140c",
"assets/assets/indikator/melodi-go.webp": "538a0c8f0376288ce5d3a33e1a213562",
"assets/assets/indikator/melodi-good.webp": "5ab26666a69ba7c633075c231dd9ca32",
"assets/assets/indikator/melodi-perfect.webp": "8047d38eb2e966627193f33c711712ec",
"assets/assets/indikator/melodi-ready.webp": "e57208e7067b51cbb9751af67f143121",
"assets/assets/indikator/melodi-timeout.webp": "252b7037ab83649981bae9bb808554f6",
"assets/assets/latar/anyaman-gelap.webp": "5322aff6e036276cb3e8960a77599f9b",
"assets/assets/latar/anyaman-rusak.webp": "21b76bbe9458a9952369cf8d1b451492",
"assets/assets/latar/anyaman-temaram.webp": "7528bfbcd78de6ff8112927a54f9e9fe",
"assets/assets/latar/kertaslusuh.webp": "9798f330bb7daad2353d2643af15b534",
"assets/assets/medals/medals-mainterus-1.webp": "cc2fb02945e178551313a7d477d2f799",
"assets/assets/medals/medals-mainterus-2.webp": "cc2fb02945e178551313a7d477d2f799",
"assets/assets/medals/medals-mainterus-3.webp": "cc2fb02945e178551313a7d477d2f799",
"assets/assets/medals/medals-mainterus-4.webp": "9bd28e48869c9a352dc9cc3cbbdfa338",
"assets/assets/medals/medals-mainterus-5.webp": "9bd28e48869c9a352dc9cc3cbbdfa338",
"assets/assets/medals/medals-mainterus-6.webp": "9bd28e48869c9a352dc9cc3cbbdfa338",
"assets/assets/medals/medals-mainterus-7.webp": "4a27a12e1e2ea32f1d1c4432ac0e911a",
"assets/assets/medals/medals-mainterus-8.webp": "4a27a12e1e2ea32f1d1c4432ac0e911a",
"assets/assets/medals/medals-mainterus-9.webp": "4a27a12e1e2ea32f1d1c4432ac0e911a",
"assets/assets/medals/medals-mainterus-maks.webp": "b3b30ce77fa1bde27e57919e0d4b8e92",
"assets/FontManifest.json": "dc3d03800ccca4601324923c0b1d6d57",
"assets/fonts/MaterialIcons-Regular.otf": "2b142ae384a89d0d6a18bc86f4e73a7a",
"assets/NOTICES": "662a88900aeaadf35536e9eed450e269",
"assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "33b7d9392238c04c131b6ce224e13711",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/shaders/stretch_effect.frag": "40d68efbbf360632f614c731219e95f0",
"canvaskit/canvaskit.js": "8331fe38e66b3a898c4f37648aaf7ee2",
"canvaskit/canvaskit.js.symbols": "a3c9f77715b642d0437d9c275caba91e",
"canvaskit/canvaskit.wasm": "9b6a7830bf26959b200594729d73538e",
"canvaskit/chromium/canvaskit.js": "a80c765aaa8af8645c9fb1aae53f9abf",
"canvaskit/chromium/canvaskit.js.symbols": "e2d09f0e434bc118bf67dae526737d07",
"canvaskit/chromium/canvaskit.wasm": "a726e3f75a84fcdf495a15817c63a35d",
"canvaskit/skwasm.js": "8060d46e9a4901ca9991edd3a26be4f0",
"canvaskit/skwasm.js.symbols": "3a4aadf4e8141f284bd524976b1d6bdc",
"canvaskit/skwasm.wasm": "7e5f3afdd3b0747a1fd4517cea239898",
"canvaskit/skwasm_heavy.js": "740d43a6b8240ef9e23eed8c48840da4",
"canvaskit/skwasm_heavy.js.symbols": "0755b4fb399918388d71b59ad390b055",
"canvaskit/skwasm_heavy.wasm": "b0be7910760d205ea4e011458df6ee01",
"favicon.png": "5dcef449791fa27946b3d35ad8803796",
"flutter.js": "24bc71911b75b5f8135c949e27a2984e",
"flutter_bootstrap.js": "e4ad8b597520a6fc2b6719e67cf0e549",
"icons/Icon-192.png": "ac9a721a12bbc803b44f645561ecb1e1",
"icons/Icon-512.png": "96e752610906ba2a93c65f8abe1645f1",
"icons/Icon-maskable-192.png": "c457ef57daa1d16f64b27b786ec2ea3c",
"icons/Icon-maskable-512.png": "301a7604d45b3e739efc881eb04896ea",
"index.html": "33c23d70fce6ec6cd5a5437faad62bfb",
"/": "33c23d70fce6ec6cd5a5437faad62bfb",
"main.dart.js": "b4b59b1c9ea39b1058d5e66223f39ce6",
"manifest.json": "f97a7901c6cdeda67c10971002bfbbb1",
"version.json": "96757f469589dbd14b150fd2604bdc12",
"_headers": "c9bb9770e99cf12d6852ca214ddfaf85",
"_redirects": "24451388c2fc69419fac47ca08311257"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
