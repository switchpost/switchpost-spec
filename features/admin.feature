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

@admin
Feature: Admin Operations
  As a platform administrator
  I want to manage tenants and system-wide settings
  So that I can configure the SwitchPost platform

  Background:
    Given a SwitchPost client with admin credentials

  @smoke
  Scenario: Create a new tenant
    When I create a tenant with the following properties:
      | name         | e2e-admin-tenant      |
      | display_name | E2E Admin Test Tenant |
    Then the response status should be 201
    And the response should include a "tenant" object
    And the tenant should have an ID
    And the tenant name should be "e2e-admin-tenant"
    And the tenant display_name should be "E2E Admin Test Tenant"
    And the tenant should have audit timestamps
    And the response should include an "api_key" string
    And the response should include a "principal_id" string

    # Verify the returned API key can authenticate against the new tenant
    When I create a new client using the returned API key
    And I list tasks using the new client
    Then the response status should be 200

  Scenario: Create a tenant with duplicate name fails
    When I create a tenant with the following properties:
      | name         | e2e-admin-dup-tenant      |
      | display_name | E2E Admin Dup Test Tenant |
    Then the response status should be 201

    When I create a tenant with the following properties:
      | name         | e2e-admin-dup-tenant          |
      | display_name | E2E Admin Dup Test Tenant Two |
    Then the response status should be 409

  Scenario: Get system settings
    When I get the system settings
    Then the response status should be 200
    And the system settings should have a "max_tasks_per_tenant" integer
    And the system settings should have a "max_concurrent_runs_per_tenant" integer
    And the system settings should have a "default_worker_concurrency" integer
    And the system settings should have a "run_archival_batch_size" integer
    And the system settings should have a "run_archival_after_days" value or null

  Scenario: Update system settings with run_archival_after_days
    When I get the system settings
    Then the response status should be 200
    And I save the current system settings

    When I update the system settings with the following properties:
      | run_archival_after_days | 90 |
    Then the response status should be 200
    And the system settings run_archival_after_days should be 90

    When I get the system settings
    Then the response status should be 200
    And the system settings run_archival_after_days should be 90

    # Restore original settings
    When I restore the original system settings
    Then the response status should be 200

  Scenario: Update system settings and verify changes
    # Read current settings for restore
    When I get the system settings
    Then the response status should be 200
    And I save the current system settings

    # Update
    When I update the system settings with the following properties:
      | max_tasks_per_tenant           | 500 |
      | max_concurrent_runs_per_tenant | 100 |
      | default_worker_concurrency     | 10  |
      | run_archival_batch_size        | 200 |
    Then the response status should be 200
    And the system settings max_tasks_per_tenant should be 500
    And the system settings max_concurrent_runs_per_tenant should be 100
    And the system settings default_worker_concurrency should be 10
    And the system settings run_archival_batch_size should be 200

    # Verify persistence via fresh read
    When I get the system settings
    Then the response status should be 200
    And the system settings max_tasks_per_tenant should be 500

    # Restore original settings
    When I restore the original system settings
    Then the response status should be 200

  Scenario: Non-admin user cannot access admin endpoints
    Given a SwitchPost client with valid credentials
    When I attempt to get the system settings
    Then the response status should be 403

  Scenario: Non-admin user cannot create tenants
    Given a SwitchPost client with valid credentials
    When I attempt to create a tenant with the following properties:
      | name         | e2e-admin-forbidden       |
      | display_name | E2E Admin Forbidden Tenant |
    Then the response status should be 403
