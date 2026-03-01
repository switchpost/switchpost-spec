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

@principals
Feature: Principal Management
  As an API consumer
  I want to manage principals (API keys and users)
  So that I can control access to SwitchPost resources

  Background:
    Given a SwitchPost client with valid credentials

  @smoke
  Scenario: Full API key principal CRUD lifecycle
    # Create
    When I create a principal with the following properties:
      | type | api_key               |
      | name | e2e-principal-api-key |
    Then the response status should be 201
    And the response should include a "principal" object
    And the principal should have a "prin_" prefixed ID
    And the principal name should be "e2e-principal-api-key"
    And the principal type should be "api_key"
    And the principal should have audit timestamps
    And the response should include an "api_key" string
    And the principal should have a key_prefix

    # Read
    When I get the principal by its ID
    Then the response status should be 200
    And the principal name should be "e2e-principal-api-key"
    And the principal type should be "api_key"

    # Delete
    When I delete the principal
    Then the response status should be 204

    # Verify deletion
    When I get the principal by its ID
    Then the response status should be 404

  Scenario: Create an API key principal with expiration
    When I create a principal with the following properties:
      | type       | api_key                |
      | name       | e2e-principal-expiring |
      | expires_at | 2099-12-31T23:59:59Z   |
    Then the response status should be 201
    And the principal expires_at should be present

    # Cleanup
    When I delete the principal
    Then the response status should be 204

  Scenario: Create a user principal
    When I create a principal with the following properties:
      | type           | user                   |
      | name           | e2e-principal-user     |
      | email          | e2e-test@example.com   |
      | oauth_provider | github                 |
      | oauth_subject  | gh-user-12345          |
    Then the response status should be 201
    And the principal type should be "user"
    And the principal name should be "e2e-principal-user"
    And the principal email should be "e2e-test@example.com"

    # Cleanup
    When I delete the principal
    Then the response status should be 204

  Scenario: Rotate an API key
    When I create a principal with the following properties:
      | type | api_key                    |
      | name | e2e-principal-rotate-key   |
    Then the response status should be 201
    And the response should include an "api_key" string
    And I save the original API key

    When I rotate the API key for the principal
    Then the response status should be 200
    And the response should include an "api_key" string
    And the new API key should differ from the original API key

    # Verify the new key works
    When I create a new client using the returned API key
    And I list tasks using the new client
    Then the response status should be 200

    # Verify the old key no longer works
    When I create a new client using the original API key
    And I list tasks using the new client
    Then the response status should be 401

    # Cleanup using the original client
    When I delete the principal using the original client
    Then the response status should be 204

  Scenario: List principals with offset pagination
    # Create multiple principals
    When I create a principal with the following properties:
      | type | api_key              |
      | name | e2e-principal-list-a |
    And I create a principal with the following properties:
      | type | api_key              |
      | name | e2e-principal-list-b |
    And I create a principal with the following properties:
      | type | api_key              |
      | name | e2e-principal-list-c |

    When I list principals with limit 2 and offset 0
    Then the response status should be 200
    And the principal list should have an "items" array
    And the principal list should have a "total" count of at least 3
    And the principal list "limit" should be 2
    And the principal list "offset" should be 0
    And the principal list "items" should contain at most 2 principals

    When I list principals with limit 2 and offset 2
    Then the response status should be 200
    And the principal list "offset" should be 2
    And the principal list "items" should contain at least 1 principal

    # Cleanup
    When I delete all principals with name prefix "e2e-principal-list-"

  Scenario: List principals with default pagination
    When I list principals
    Then the response status should be 200
    And the principal list should have an "items" array
    And the principal list should have a "total" count
    And the principal list should have an "offset" value
    And the principal list should have a "limit" value

  Scenario: Get non-existent principal returns 404
    When I get a principal with ID "prin_nonexistent999999"
    Then the response status should be 404

  Scenario: Delete non-existent principal returns 404
    When I delete a principal with ID "prin_nonexistent999999"
    Then the response status should be 404

  Scenario: Created API key can authenticate
    When I create a principal with the following properties:
      | type | api_key                   |
      | name | e2e-principal-auth-test   |
    Then the response status should be 201
    And the response should include an "api_key" string

    When I create a new client using the returned API key
    And I list tasks using the new client
    Then the response status should be 200

    # Cleanup using the original client
    When I delete the principal using the original client
    Then the response status should be 204
