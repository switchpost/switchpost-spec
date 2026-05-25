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

@system
Feature: System Unseal
  As a platform operator
  I want to bootstrap the first admin key via POST /system/unseal
  So that I can set up a fresh SwitchPost instance

  @smoke
  Scenario: Unseal a fresh instance
    Given a SwitchPost instance with no admin key configured
    And unseal is enabled
    When I POST to "/system/unseal" with no body
    Then the response status should be 201
    And the response should include an "admin_key" string
    And the admin_key should start with "sp_admin_"
    And the admin_key should be at least 32 characters long

    # Verify the returned key works for admin operations
    When I create a new admin client using the returned admin_key
    And I get the system settings using the admin client
    Then the response status should be 200

  Scenario: Unseal fails when admin key already exists
    Given a SwitchPost instance with an admin key configured
    And unseal is enabled
    When I POST to "/system/unseal" with no body
    Then the response status should be 409
    And the response should include an "error" string
    And the error should mention "already exists"

  Scenario: Unseal is idempotent conflict
    Given a SwitchPost instance with no admin key configured
    And unseal is enabled
    When I POST to "/system/unseal" with no body
    Then the response status should be 201
    And the response should include an "admin_key" string

    When I POST to "/system/unseal" with no body
    Then the response status should be 409

  @skip
  Scenario: Unseal is disabled by default
    Given a SwitchPost instance with default configuration
    When I POST to "/system/unseal" with no body
    Then the response status should be 404

  Scenario: Unseal does not require authentication
    Given a SwitchPost instance with no admin key configured
    And unseal is enabled
    When I POST to "/system/unseal" with no authentication
    Then the response status should be 201
    And the response should include an "admin_key" string
