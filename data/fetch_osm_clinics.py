"""Export healthcare facilities for Manda Upazila (Naogaon / Rajshahi) from OSM Overpass API.

Writes a compact JSON list to `app/assets/clinics/demo_clinics.json` with schema:
  id, nameBn, nameEn, type (hospital|clinic|pharmacy), lat, lon, phone, address

Large raw `.osm` dumps are never written to disk per `rules.md`.
"""

from __future__ import annotations

import json
import ssl
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

OVERPASS_URL = "https://overpass-api.de/api/interpreter"
# Bounding box covering Manda Upazila, Naogaon & nearby Rajshahi corridor.
BBOX = (24.62, 88.52, 24.90, 88.88)

OUTPUT_PATH = (
    Path(__file__).resolve().parents[1]
    / "app"
    / "assets"
    / "clinics"
    / "demo_clinics.json"
)

# Curated local baseline facilities for Manda Upazila in case Overpass returns
# sparse Bangla names or is temporarily rate-limited.
CURATED_BASELINE: list[dict[str, object]] = [
    {
        "id": "manda_uhc",
        "nameBn": "মান্দা উপজেলা স্বাস্থ্য কমপ্লেক্স",
        "nameEn": "Manda Upazila Health Complex",
        "type": "hospital",
        "lat": 24.7738,
        "lon": 88.6857,
        "phone": "01730324501",
        "address": "Prasadpur, Manda, Naogaon",
    },
    {
        "id": "kalikapur_cc",
        "nameBn": "কালিকাপুর কমিউনিটি ক্লিনিক",
        "nameEn": "Kalikapur Community Clinic",
        "type": "clinic",
        "lat": 24.7615,
        "lon": 88.6782,
        "phone": "01800000102",
        "address": "Kalikapur, Manda, Naogaon",
    },
    {
        "id": "kusumba_usc",
        "nameBn": "কুসুম্বা ইউনিয়ন স্বাস্থ্য ও পরিবার কল্যাণ কেন্দ্র",
        "nameEn": "Kusumba Union Health & Family Welfare Center",
        "type": "clinic",
        "lat": 24.7492,
        "lon": 88.6974,
        "phone": "01700000103",
        "address": "Kusumba, Manda, Naogaon",
    },
    {
        "id": "satihat_clinic",
        "nameBn": "সতিহাট উপ-স্বাস্থ্য কেন্দ্র",
        "nameEn": "Satihat Sub-Health Center",
        "type": "clinic",
        "lat": 24.7845,
        "lon": 88.6621,
        "phone": "01700000104",
        "address": "Satihat, Manda, Naogaon",
    },
    {
        "id": "jonoseba_pharmacy",
        "nameBn": "জনসেবা ফার্মেসি",
        "nameEn": "Jonoseba Pharmacy",
        "type": "pharmacy",
        "lat": 24.7712,
        "lon": 88.6841,
        "phone": "01900000105",
        "address": "Manda Bazar, Naogaon",
    },
    {
        "id": "prasadpur_pharmacy",
        "nameBn": "প্রসাদপুর মেডিকেল হল",
        "nameEn": "Prasadpur Medical Hall",
        "type": "pharmacy",
        "lat": 24.7749,
        "lon": 88.6889,
        "phone": "01700000106",
        "address": "Prasadpur Bazar, Manda, Naogaon",
    },
    {
        "id": "naogaon_sadar_hospital",
        "nameBn": "নওগাঁ ২৫০ শয্যা জেলা সদর হাসপাতাল",
        "nameEn": "Naogaon 250-Bed District Sadar Hospital",
        "type": "hospital",
        "lat": 24.8056,
        "lon": 88.9433,
        "phone": "074162412",
        "address": "Hospital Road, Naogaon",
    },
    {
        "id": "rmch_rajshahi",
        "nameBn": "রাজশাহী মেডিকেল কলেজ হাসপাতাল",
        "nameEn": "Rajshahi Medical College Hospital",
        "type": "hospital",
        "lat": 24.3716,
        "lon": 88.5877,
        "phone": "0721772150",
        "address": "Laxmipur, Rajshahi",
    },
]


def _classify_type(tags: dict[str, str]) -> str:
    amenity = tags.get("amenity", "").lower()
    healthcare = tags.get("healthcare", "").lower()
    if amenity == "pharmacy" or healthcare == "pharmacy":
        return "pharmacy"
    if amenity == "hospital" or healthcare == "hospital":
        return "hospital"
    return "clinic"


def fetch_from_overpass() -> list[dict[str, object]]:
    """Queries Overpass API for Manda Upazila healthcare nodes/ways."""
    south, west, north, east = BBOX
    query = f"""
    [out:json][timeout:25];
    (
      node["amenity"~"hospital|clinic|doctors|pharmacy"]({south},{west},{north},{east});
      way["amenity"~"hospital|clinic|doctors|pharmacy"]({south},{west},{north},{east});
      node["healthcare"~"hospital|clinic|centre|pharmacy"]({south},{west},{north},{east});
    );
    out center 40;
    """
    encoded = urllib.parse.urlencode({"data": query}).encode("utf-8")
    req = urllib.request.Request(
        OVERPASS_URL,
        data=encoded,
        headers={"User-Agent": "OutpostHealthTriage/1.0"},
    )
    ctx = ssl.create_default_context(cafile="/etc/ssl/cert.pem")
    with urllib.request.urlopen(req, context=ctx, timeout=30) as resp:
        payload = json.loads(resp.read().decode("utf-8"))

    facilities: list[dict[str, object]] = []
    for elem in payload.get("elements", []):
        tags = elem.get("tags", {})
        name_en = tags.get("name:en") or tags.get("name") or ""
        name_bn = tags.get("name:bn") or name_en
        if not name_en and not name_bn:
            continue

        lat = elem.get("lat") or elem.get("center", {}).get("lat")
        lon = elem.get("lon") or elem.get("center", {}).get("lon")
        if lat is None or lon is None:
            continue

        address_parts = [
            tags.get("addr:street", ""),
            tags.get("addr:village", ""),
            tags.get("addr:city", ""),
        ]
        address = ", ".join(p for p in address_parts if p) or "Manda, Naogaon"
        phone = (
            tags.get("phone")
            or tags.get("contact:phone")
            or "01700000000"
        )

        facilities.append(
            {
                "id": f"osm_{elem.get('type', 'n')}_{elem.get('id')}",
                "nameBn": name_bn,
                "nameEn": name_en or name_bn,
                "type": _classify_type(tags),
                "lat": round(float(lat), 6),
                "lon": round(float(lon), 6),
                "phone": str(phone),
                "address": address,
            }
        )
    return facilities


def main() -> None:
    """Exports OSM + baseline Manda facilities into `demo_clinics.json`."""
    osm_items: list[dict[str, object]] = []
    try:
        osm_items = fetch_from_overpass()
        print(f"Fetched {len(osm_items)} facilities from Overpass API.")
    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
        print(f"Overpass unavailable ({exc}); using curated Manda baseline.")

    # Merge baseline + OSM items, deduplicating by lowercase English name.
    merged: list[dict[str, object]] = []
    seen_names: set[str] = set()
    for item in [*CURATED_BASELINE, *osm_items]:
        key = str(item["nameEn"]).strip().lower()
        if key in seen_names:
            continue
        seen_names.add(key)
        merged.append(item)

    OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT_PATH.write_text(
        json.dumps(merged, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {len(merged)} facilities to {OUTPUT_PATH}")


if __name__ == "__main__":
    main()
