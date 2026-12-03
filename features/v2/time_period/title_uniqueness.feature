Feature: User is warned about creating a block with a non-unique title
  - So that I don't accidentally create a block with the same title as an existing block
  - As an editor creating a content block
  - I want to be prompted before I create a block with a non-unique title

  Background:
    Given I am logged in
    And the organisation "Ministry of Example" exists

  Scenario: Editor is warned when making a block with a non-unique title
    Given a Time Period Edition exists
    When I try to create a time period block with a non-unique title
    Then I should see an error message indicating that the title is not unique
    When I save and continue
    Then the duplicate title validation check will have been skipped

  Scenario: Editor can save date range for block with non-unique title
    Given there are time period blocks with the same title
    When I edit the date range of one of the time period blocks
    Then I should not see an error message indicating that the title is not unique


