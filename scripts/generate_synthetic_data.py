"""
Generates synthetic Olist-style CSV files for the 8 tables that are missing
from data/, using data/olist_customers_dataset.csv as the anchor table.

Only customers.csv (the real Kaggle file) is available locally. This script
fabricates statistically-plausible data for the remaining tables so the
schema in schema/create_tables.sql can be fully populated for import into
Supabase. Row counts/ratios are chosen to roughly match the real Olist
dataset's proportions (~99k orders, ~113k order_items, ~104k payments,
~99k reviews, ~33k sellers/products, 71 categories, ~1k geolocation rows
per zip prefix bucket).

Data is FABRICATED, not scraped or downloaded. Deterministic via SEED.
"""
import csv
import random
import uuid
from datetime import datetime, timedelta

SEED = 42
random.seed(SEED)

DATA_DIR = "data"
CUSTOMERS_CSV = f"{DATA_DIR}/olist_customers_dataset.csv"

STATE_CITIES = {
    "SP": ["sao paulo", "campinas", "santos", "sorocaba", "ribeirao preto"],
    "RJ": ["rio de janeiro", "niteroi", "duque de caxias", "petropolis"],
    "MG": ["belo horizonte", "uberlandia", "contagem", "juiz de fora"],
    "RS": ["porto alegre", "caxias do sul", "pelotas", "canoas"],
    "PR": ["curitiba", "londrina", "maringa", "ponta grossa"],
    "SC": ["florianopolis", "joinville", "blumenau", "chapeco"],
    "BA": ["salvador", "feira de santana", "vitoria da conquista"],
    "DF": ["brasilia"],
    "ES": ["vitoria", "vila velha", "cariacica"],
    "GO": ["goiania", "aparecida de goiania", "anapolis"],
    "PE": ["recife", "jaboatao dos guararapes", "olinda"],
    "CE": ["fortaleza", "caucaia", "juazeiro do norte"],
    "PA": ["belem", "ananindeua", "santarem"],
    "MT": ["cuiaba", "varzea grande"],
    "MS": ["campo grande", "dourados"],
    "PB": ["joao pessoa", "campina grande"],
    "RN": ["natal", "mossoro"],
    "AL": ["maceio", "arapiraca"],
    "PI": ["teresina", "parnaiba"],
    "SE": ["aracaju"],
    "AM": ["manaus"],
    "RO": ["porto velho"],
    "TO": ["palmas"],
    "AC": ["rio branco"],
    "AP": ["macapa"],
    "RR": ["boa vista"],
    "MA": ["sao luis"],
}

PRODUCT_CATEGORIES_PT_EN = {
    "cama_mesa_banho": "bed_bath_table",
    "esporte_lazer": "sports_leisure",
    "moveis_decoracao": "furniture_decor",
    "beleza_saude": "health_beauty",
    "utilidades_domesticas": "housewares",
    "informatica_acessorios": "computers_accessories",
    "brinquedos": "toys",
    "relogios_presentes": "watches_gifts",
    "telefonia": "telephony",
    "automotivo": "auto",
    "cool_stuff": "cool_stuff",
    "moveis_escritorio": "office_furniture",
    "papelaria": "stationery",
    "ferramentas_jardim": "garden_tools",
    "eletronicos": "electronics",
    "perfumaria": "perfumery",
    "bebes": "baby",
    "fashion_bolsas_e_acessorios": "fashion_bags_accessories",
    "pet_shop": "pet_shop",
    "moveis_sala": "furniture_living_room",
    "construcao_ferramentas_construcao": "construction_tools_construction",
    "eletrodomesticos": "home_appliances",
    "climatizacao": "air_conditioning",
    "alimentos": "food",
    "livros_interesse_geral": "books_general_interest",
    "moveis_quarto": "furniture_bedroom",
    "malas_acessorios": "luggage_accessories",
    "market_place": "market_place",
    "eletroportateis": "small_appliances",
    "casa_conforto": "home_comfort",
    "agro_industria_e_comercio": "agro_industry_and_commerce",
    "moveis_cozinha_area_de_servico_jantar_e_jardim": "kitchen_dining_laundry_garden_furniture",
    "sinalizacao_e_seguranca": "signaling_and_security",
    "industria_comercio_e_negocios": "industry_commerce_and_business",
    "musica": "music",
    "artes": "art",
    "livros_tecnicos": "books_technical",
    "livros_importados": "books_imported",
    "cine_foto": "cine_photo",
    "instrumentos_musicais": "musical_instruments",
    "artigos_de_festas": "party_supplies",
    "tablets_impressao_imagem": "tablets_printing_image",
    "fashion_calcados": "fashion_shoes",
    "consoles_games": "consoles_games",
    "fashion_roupa_masculina": "fashion_male_clothing",
    "pcs": "computers",
    "dvds_blu_ray": "dvds_blu_ray",
    "portateis_cozinha_e_preparadores_de_alimentos": "kitchen_portable_and_food_preparers",
    "flores": "flowers",
    "artigos_de_natal": "christmas_supplies",
    "seguros_e_servicos": "security_and_services",
}

PAYMENT_TYPES = ["credit_card", "boleto", "voucher", "debit_card"]
PAYMENT_WEIGHTS = [0.74, 0.19, 0.05, 0.02]

ORDER_STATUS = ["delivered", "shipped", "canceled", "processing", "invoiced", "unavailable"]
ORDER_STATUS_WEIGHTS = [0.92, 0.03, 0.02, 0.01, 0.01, 0.01]

REVIEW_COMMENTS = {
    5: [("Otimo produto", "Chegou antes do prazo, super recomendo!"),
        ("Excelente", "Produto de qualidade, entrega rapida.")],
    4: [("Bom", "Gostei bastante, so demorou um pouco na entrega."),
        ("Recomendo", "Produto conforme anunciado.")],
    3: [("Regular", "Produto ok, nada excepcional."),
        (None, "Cumpriu o que prometia.")],
    2: [("Nao gostei muito", "Qualidade abaixo do esperado."),
        (None, "Entrega atrasou bastante.")],
    1: [("Pessimo", "Produto veio com defeito."),
        ("Nao recomendo", "Nunca chegou, pedi reembolso.")],
}


def gen_id():
    return uuid.uuid4().hex


def random_date(start, end):
    delta = end - start
    seconds = random.randint(0, int(delta.total_seconds()))
    return start + timedelta(seconds=seconds)


def load_customers():
    rows = []
    with open(CUSTOMERS_CSV, encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            rows.append(row)
    return rows


def write_csv(path, header, rows):
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
    print(f"wrote {len(rows):>7} rows -> {path}")


def gen_category_translation():
    rows = [(pt, en) for pt, en in PRODUCT_CATEGORIES_PT_EN.items()]
    write_csv(
        f"{DATA_DIR}/product_category_name_translation.csv",
        ["product_category_name", "product_category_name_english"],
        rows,
    )
    return list(PRODUCT_CATEGORIES_PT_EN.keys())


def gen_geolocation(customers):
    zip_state_city = {}
    for c in customers:
        zip_state_city.setdefault(
            c["customer_zip_code_prefix"], (c["customer_state"], c["customer_city"])
        )
    rows = []
    for zip_prefix, (state, city) in zip_state_city.items():
        base_lat = random.uniform(-33.0, 4.0)
        base_lng = random.uniform(-73.0, -35.0)
        for _ in range(random.randint(1, 3)):
            lat = base_lat + random.uniform(-0.05, 0.05)
            lng = base_lng + random.uniform(-0.05, 0.05)
            rows.append((zip_prefix, round(lat, 6), round(lng, 6), city, state))
    write_csv(
        f"{DATA_DIR}/olist_geolocation_dataset.csv",
        [
            "geolocation_zip_code_prefix",
            "geolocation_lat",
            "geolocation_lng",
            "geolocation_city",
            "geolocation_state",
        ],
        rows,
    )


def gen_sellers(n=3095):
    rows = []
    ids = []
    states = list(STATE_CITIES.keys())
    weights = [1] * len(states)
    for _ in range(n):
        sid = gen_id()
        ids.append(sid)
        state = random.choices(states, weights=weights, k=1)[0]
        city = random.choice(STATE_CITIES[state])
        zip_prefix = random.randint(1000, 99999)
        rows.append((sid, zip_prefix, city, state))
    write_csv(
        f"{DATA_DIR}/olist_sellers_dataset.csv",
        ["seller_id", "seller_zip_code_prefix", "seller_city", "seller_state"],
        rows,
    )
    return ids


def gen_products(categories, n=32951):
    rows = []
    ids = []
    for _ in range(n):
        pid = gen_id()
        ids.append(pid)
        cat = random.choice(categories) if random.random() > 0.02 else ""
        rows.append(
            (
                pid,
                cat,
                random.randint(5, 60),
                random.randint(50, 3000),
                random.randint(1, 8),
                random.randint(50, 30000),
                random.randint(5, 100),
                random.randint(2, 60),
                random.randint(5, 60),
            )
        )
    write_csv(
        f"{DATA_DIR}/olist_products_dataset.csv",
        [
            "product_id",
            "product_category_name",
            "product_name_lenght",
            "product_description_lenght",
            "product_photos_qty",
            "product_weight_g",
            "product_length_cm",
            "product_height_cm",
            "product_width_cm",
        ],
        rows,
    )
    return ids


def gen_orders(customers, start=datetime(2016, 9, 4), end=datetime(2018, 10, 17)):
    rows = []
    ids = []
    for c in customers:
        oid = gen_id()
        ids.append((oid, c["customer_id"]))
        status = random.choices(ORDER_STATUS, weights=ORDER_STATUS_WEIGHTS, k=1)[0]
        purchase_ts = random_date(start, end)
        approved_at = purchase_ts + timedelta(hours=random.randint(1, 48))
        carrier_date = approved_at + timedelta(days=random.randint(0, 3))
        customer_date = carrier_date + timedelta(days=random.randint(1, 15))
        estimated = purchase_ts + timedelta(days=random.randint(10, 45))

        if status in ("processing", "invoiced", "canceled", "unavailable"):
            approved_at_s = approved_at.isoformat(sep=" ") if status != "canceled" or random.random() > 0.5 else ""
            carrier_date_s = ""
            customer_date_s = ""
        elif status == "shipped":
            approved_at_s = approved_at.isoformat(sep=" ")
            carrier_date_s = carrier_date.isoformat(sep=" ")
            customer_date_s = ""
        else:
            approved_at_s = approved_at.isoformat(sep=" ")
            carrier_date_s = carrier_date.isoformat(sep=" ")
            customer_date_s = customer_date.isoformat(sep=" ")

        rows.append(
            (
                oid,
                c["customer_id"],
                status,
                purchase_ts.isoformat(sep=" "),
                approved_at_s,
                carrier_date_s,
                customer_date_s,
                estimated.isoformat(sep=" "),
            )
        )
    write_csv(
        f"{DATA_DIR}/olist_orders_dataset.csv",
        [
            "order_id",
            "customer_id",
            "order_status",
            "order_purchase_timestamp",
            "order_approved_at",
            "order_delivered_carrier_date",
            "order_delivered_customer_date",
            "order_estimated_delivery_date",
        ],
        rows,
    )
    return ids  # list of (order_id, customer_id)


def gen_order_items(orders, product_ids, seller_ids):
    rows = []
    for oid, _ in orders:
        n_items = random.choices([1, 2, 3, 4], weights=[0.85, 0.1, 0.03, 0.02], k=1)[0]
        for item_id in range(1, n_items + 1):
            price = round(random.uniform(10, 800), 2)
            freight = round(random.uniform(5, 80), 2)
            ship_limit = random_date(datetime(2016, 9, 4), datetime(2018, 11, 1))
            rows.append(
                (
                    oid,
                    item_id,
                    random.choice(product_ids),
                    random.choice(seller_ids),
                    ship_limit.isoformat(sep=" "),
                    price,
                    freight,
                )
            )
    write_csv(
        f"{DATA_DIR}/olist_order_items_dataset.csv",
        [
            "order_id",
            "order_item_id",
            "product_id",
            "seller_id",
            "shipping_limit_date",
            "price",
            "freight_value",
        ],
        rows,
    )
    return rows


def gen_payments(orders, order_totals):
    rows = []
    for oid, _ in orders:
        total = order_totals.get(oid, round(random.uniform(20, 500), 2))
        n_seq = random.choices([1, 2], weights=[0.95, 0.05], k=1)[0]
        remaining = total
        for seq in range(1, n_seq + 1):
            ptype = random.choices(PAYMENT_TYPES, weights=PAYMENT_WEIGHTS, k=1)[0]
            installments = random.randint(1, 10) if ptype == "credit_card" else 1
            value = round(remaining, 2) if seq == n_seq else round(remaining / 2, 2)
            remaining -= value
            rows.append((oid, seq, ptype, installments, value))
    write_csv(
        f"{DATA_DIR}/olist_order_payments_dataset.csv",
        [
            "order_id",
            "payment_sequential",
            "payment_type",
            "payment_installments",
            "payment_value",
        ],
        rows,
    )


def gen_reviews(orders):
    rows = []
    for oid, _ in orders:
        if random.random() > 0.998:
            continue  # tiny fraction of orders have no review
        score = random.choices([5, 4, 3, 2, 1], weights=[0.57, 0.19, 0.11, 0.06, 0.07], k=1)[0]
        title, message = random.choice(REVIEW_COMMENTS[score])
        creation = random_date(datetime(2016, 10, 1), datetime(2018, 11, 1))
        answer = creation + timedelta(days=random.randint(0, 20))
        rows.append(
            (
                gen_id(),
                oid,
                score,
                title or "",
                message or "",
                creation.isoformat(sep=" "),
                answer.isoformat(sep=" "),
            )
        )
    write_csv(
        f"{DATA_DIR}/olist_order_reviews_dataset.csv",
        [
            "review_id",
            "order_id",
            "review_score",
            "review_comment_title",
            "review_comment_message",
            "review_creation_date",
            "review_answer_timestamp",
        ],
        rows,
    )


def main():
    customers = load_customers()
    print(f"loaded {len(customers)} customers")

    categories = gen_category_translation()
    gen_geolocation(customers)
    seller_ids = gen_sellers()
    product_ids = gen_products(categories)
    orders = gen_orders(customers)

    items = gen_order_items(orders, product_ids, seller_ids)
    order_totals = {}
    for oid, _item_id, _pid, _sid, _ship, price, freight in items:
        order_totals[oid] = order_totals.get(oid, 0) + price + freight

    gen_payments(orders, order_totals)
    gen_reviews(orders)

    print("done")


if __name__ == "__main__":
    main()
