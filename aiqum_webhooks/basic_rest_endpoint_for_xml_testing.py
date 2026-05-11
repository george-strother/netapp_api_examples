import logging
from http.server import HTTPServer, BaseHTTPRequestHandler
import json
from datetime import datetime

# Configure logging
logging.basicConfig(
    filename='post_requests.log',
    level=logging.INFO,
    format='%(asctime)s - %(message)s'
)

class WebhookHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        """Handle POST requests with XML or JSON data"""
        # Handle Expect: 100-continue
        if self.headers.get('Expect', '').lower() == '100-continue':
            self.send_response(100)
            self.end_headers()
        
        # Read body - handle both Content-Length and chunked transfer encoding
        if 'Content-Length' in self.headers:
            content_length = int(self.headers.get('Content-Length', 0))
            body = self.rfile.read(content_length).decode('utf-8')
        else:
            # For chunked encoding, read until end
            body = self.rfile.read().decode('utf-8')
        
        # Get content type
        content_type = self.headers.get('Content-Type', '').lower()
        
        # Log headers
        logging.info("=" * 80)
        logging.info("POST Request Received")
        logging.info("-" * 80)
        logging.info("Headers:")
        for header, value in self.headers.items():
            logging.info(f"  {header}: {value}")
        
        # Log body/content - pretty print JSON if applicable
        logging.info("-" * 80)
        logging.info("Body/Content:")
        if 'application/json' in content_type:
            try:
                json_data = json.loads(body)
                logging.info(json.dumps(json_data, indent=2))
            except json.JSONDecodeError:
                logging.info(body)
        else:
            logging.info(body)
        logging.info("=" * 80 + "\n")
        
        # Send response
        self.send_response(200)
        self.send_header('Content-type', 'application/json')
        self.end_headers()
        response = json.dumps({'status': 'received', 'message': 'Data logged successfully'})
        self.wfile.write(response.encode('utf-8'))
    
    def log_message(self, format, *args):
        """Suppress default logging"""
        return

def run_server(host='0.0.0.0', port=8000):
    """Start the HTTP server"""
    server_address = (host, port)
    httpd = HTTPServer(server_address, WebhookHandler)
    print(f"Server running on {host}:{port}")
    print(f"Logging to: post_requests.log")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nServer stopped")
        httpd.server_close()

if __name__ == '__main__':
    run_server()
