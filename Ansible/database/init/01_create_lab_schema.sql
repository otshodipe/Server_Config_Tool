CREATE TABLE IF NOT EXISTS lab_nodes (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  hostname text NOT NULL UNIQUE,
  role text NOT NULL,
  ip_address inet NOT NULL,
  ssh_port integer NOT NULL,
  web_url text NOT NULL,
  managed_by text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

INSERT INTO lab_nodes (hostname, role, ip_address, ssh_port, web_url, managed_by)
VALUES
  ('linux1', 'web-server', '172.28.0.41', 2221, 'http://linux1.lab', 'ansible, puppet'),
  ('linux2', 'web-server', '172.28.0.42', 2222, 'http://linux2.lab', 'ansible, puppet'),
  ('linux3', 'web-server', '172.28.0.43', 2223, 'http://linux3.lab', 'ansible, puppet'),
  ('linux4', 'web-server', '172.28.0.44', 2224, 'http://linux4.lab', 'ansible, puppet'),
  ('linux5', 'web-server', '172.28.0.45', 2225, 'http://linux5.lab', 'ansible, puppet')
ON CONFLICT (hostname) DO UPDATE SET
  role = EXCLUDED.role,
  ip_address = EXCLUDED.ip_address,
  ssh_port = EXCLUDED.ssh_port,
  web_url = EXCLUDED.web_url,
  managed_by = EXCLUDED.managed_by;

CREATE TABLE IF NOT EXISTS service_endpoints (
  id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  service_name text NOT NULL UNIQUE,
  lab_dns_name text NOT NULL,
  internal_url text NOT NULL,
  mac_url text,
  description text NOT NULL
);

INSERT INTO service_endpoints (service_name, lab_dns_name, internal_url, mac_url, description)
VALUES
  ('load_balancer', 'app.lab', 'http://app.lab', 'http://localhost:8090', 'Nginx load balancer for the five web containers'),
  ('prometheus', 'prometheus.lab', 'http://prometheus.lab:9090', 'http://localhost:9090', 'Metrics collector and time-series database'),
  ('grafana', 'grafana.lab', 'http://grafana.lab:3000', 'http://localhost:3000', 'Monitoring dashboard UI'),
  ('postgres', 'postgres.lab', 'postgres://postgres.lab:5432/lab_inventory', 'localhost:5432', 'PostgreSQL database for lab inventory data'),
  ('pgadmin', 'pgadmin.lab', 'http://pgadmin.lab', 'http://localhost:5050', 'Browser UI for PostgreSQL')
ON CONFLICT (service_name) DO UPDATE SET
  lab_dns_name = EXCLUDED.lab_dns_name,
  internal_url = EXCLUDED.internal_url,
  mac_url = EXCLUDED.mac_url,
  description = EXCLUDED.description;
