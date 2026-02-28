# Copyright 2026 SwitchPost Authors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

@settings
Feature: Tenant Settings
  As an API consumer
  I want to read and update tenant settings
  So that I can configure tenant-level defaults and limits

  Background:
    Given a SwitchPost client with valid credentials

  @smoke
  Scenario: Get tenant settings
    When I get the tenant settings
    Then the response status should be 200
    And the settings should have a "version" integer
    And the settings should have a "default_max_attempts" integer
    And the settings should have a "default_initial_delay_ms" integer
    And the settings should have a "webhook_allowed_domains" value
    And the settings should have an "oauth_auto_provisioning" boolean
    And the settings should have an "api_rate_limit_per_minute" integer
    And the settings should have an "api_rate_limit_burst_size" integer
    And the settings should have a "max_batch_size" integer
    And the settings should have a "default_priority" integer

  Scenario: Update tenant settings and verify changes
    # Read current settings for restore
    When I get the tenant settings
    Then the response status should be 200
    And I save the current settings

    # Update
    When I update the tenant settings with the following properties:
      | default_max_attempts      | 5     |
      | default_initial_delay_ms  | 2000  |
      | api_rate_limit_per_minute | 600   |
      | api_rate_limit_burst_size | 100   |
      | max_batch_size            | 50    |
      | default_priority          | 3     |
      | oauth_auto_provisioning   | false |
    Then the response status should be 200
    And the settings default_max_attempts should be 5
    And the settings default_initial_delay_ms should be 2000
    And the settings api_rate_limit_per_minute should be 600
    And the settings api_rate_limit_burst_size should be 100
    And the settings max_batch_size should be 50
    And the settings default_priority should be 3
    And the settings oauth_auto_provisioning should be false

    # Verify persistence via fresh read
    When I get the tenant settings
    Then the response status should be 200
    And the settings default_max_attempts should be 5

    # Restore original settings
    When I restore the original tenant settings
    Then the response status should be 200

  Scenario: Update webhook allowed domains
    When I get the tenant settings
    Then the response status should be 200
    And I save the current settings

    When I update the tenant settings with the following properties:
      | webhook_allowed_domains | ["example.com", "httpbin.org"] |
    Then the response status should be 200
    And the settings webhook_allowed_domains should contain "example.com"
    And the settings webhook_allowed_domains should contain "httpbin.org"

    # Restore original settings
    When I restore the original tenant settings
    Then the response status should be 200

  Scenario: Update default result TTL
    When I get the tenant settings
    Then the response status should be 200
    And I save the current settings

    When I update the tenant settings with the following properties:
      | default_result_ttl_seconds | 7200 |
    Then the response status should be 200
    And the settings default_result_ttl_seconds should be 7200

    # Restore original settings
    When I restore the original tenant settings
    Then the response status should be 200

  Scenario: Settings round-trip preserves all fields
    When I get the tenant settings
    Then the response status should be 200
    And I save the current settings

    When I update the tenant settings with the saved settings
    Then the response status should be 200

    When I get the tenant settings
    Then the response status should be 200
    And the settings should match the saved settings
