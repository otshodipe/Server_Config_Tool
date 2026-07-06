#!groovy

import hudson.security.FullControlOnceLoggedInAuthorizationStrategy
import hudson.security.HudsonPrivateSecurityRealm
import jenkins.model.Jenkins

def instance = Jenkins.get()
def adminUser = System.getenv('JENKINS_ADMIN_ID')
def adminPassword = System.getenv('JENKINS_ADMIN_PASSWORD')
def keycloakEnabled = System.getenv('JENKINS_OIDC_CLIENT_SECRET')

if (adminUser?.trim() && adminPassword?.trim() && !keycloakEnabled?.trim()) {
  def realm = new HudsonPrivateSecurityRealm(false)
  realm.createAccount(adminUser, adminPassword)
  instance.setSecurityRealm(realm)

  def strategy = new FullControlOnceLoggedInAuthorizationStrategy()
  strategy.setAllowAnonymousRead(false)
  instance.setAuthorizationStrategy(strategy)

  instance.save()
}
