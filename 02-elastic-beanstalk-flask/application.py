from flask import Flask, jsonify

# EB looks for 'application' callable by default
application = Flask(__name__)

@application.route('/')
def hello_world():
    return jsonify({
        "status": "success",
        "message": "Hello from Python Flask deployed on AWS Elastic Beanstalk!"
    })

@application.route('/health')
def health_check():
    return jsonify({"status": "healthy"}), 200

if __name__ == '__main__':
    # Running locally
    application.run(host='0.0.0.0', port=5000, debug=True)
