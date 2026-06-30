class apache_site (
  String $package_name = 'apache2',
  String $service_name = 'apache2',
  String $web_root = '/var/www/html',
  String $index_path = '/var/www/html/index.html',
) {
  package { $package_name:
    ensure => installed,
  }

  file { $web_root:
    ensure => directory,
    mode   => '0755',
  }

  file { $index_path:
    ensure  => file,
    content => epp('apache_site/index.html.epp'),
    mode    => '0644',
    require => [
      Package[$package_name],
      File[$web_root],
    ],
    notify  => Service[$service_name],
  }

  service { $service_name:
    ensure     => running,
    enable     => true,
    hasrestart => true,
    require    => Package[$package_name],
  }
}
