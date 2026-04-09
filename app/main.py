from flask import Flask, jsonify, request

app = Flask(__name__)

items = []


@app.route("/")
def index():
    return jsonify({"message": "Flask API en funcionamiento", "status": "ok"})


@app.route("/health")
def health():
    return jsonify({"status": "healthy"})


@app.route("/api/items", methods=["GET"])
def get_items():
    return jsonify({"items": items})


@app.route("/api/items", methods=["POST"])
def create_item():
    data = request.get_json()
    if not data or "nombre" not in data:
        return jsonify({"error": "Campo 'nombre' requerido"}), 400
    item = {"id": len(items) + 1, "nombre": data["nombre"]}
    items.append(item)
    return jsonify({"item": item}), 201


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
