
from flask import Flask, request, jsonify

app = Flask(__name__)


@app.route("/", methods=["GET"])
def home():
    return jsonify({
        "success": True,
        "message": "Robotic Arm Communication Server is running"
    })


@app.route("/start", methods=["POST"])
def start_mission():
    data = request.get_json()

    if not data:
        return jsonify({
            "success": False,
            "message": "No mission data received"
        }), 400

    object_name = data.get("object", "")
    mode = data.get("mode", "Laser Mode")

    return jsonify({
        "success": True,
        "message": "Mission request received",
        "object": object_name,
        "mode": mode
    })


@app.route("/stop", methods=["POST"])
def stop_mission():
    return jsonify({
        "success": True,
        "message": "Stop request received"
    })


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
