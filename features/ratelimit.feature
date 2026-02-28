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

@ratelimit
Feature: API Rate Limiting
  As an API consumer
  I want the API to enforce rate limits
  So that the platform remains stable under load

  Background:
    Given a SwitchPost client with valid credentials

  @smoke
  Scenario: Responses include rate limit headers
    When I list tasks
    Then the response status should be 200
    And the response should have an "X-RateLimit-Limit" header
    And the response should have an "X-RateLimit-Remaining" header
    And the response should have an "X-RateLimit-Reset" header
    And the X-RateLimit-Remaining should be less than or equal to X-RateLimit-Limit

  Scenario: Exceeding rate limit returns 429
    # Configure a very low rate limit for testing
    When I get the tenant settings
    Then the response status should be 200
    And I save the current settings

    When I update the tenant settings with the following properties:
      | api_rate_limit_per_minute | 1 |
      | api_rate_limit_burst_size | 1 |
    Then the response status should be 200

    # First request should succeed
    When I list tasks
    Then the response status should be 200

    # Subsequent request within the same minute should be rate limited
    When I list tasks
    Then the response status should be 429
    And the response should have a "Retry-After" header
    And the error response should have a "status" of 429
    And the error response should have a "title" string

    # Restore original settings
    When I restore the original tenant settings
    Then the response status should be 200
