require_relative "../support/stubs"
require_relative "../support/helpers"
require "gds_api/test_helpers/publishing_api"

# Suppress noisy Sidekiq logging in the test output
# Sidekiq.configure_client do |cfg|
#   cfg.logger.level = ::Logger::WARN
# end

When("I click to create an object") do
  @action = "create"
  click_link "Create content block"
end

When("I choose to delete the in-progress draft") do
  click_button "Delete draft"
end

When("I click the cancel link") do
  click_link "Cancel"
end

Then(/^I click on page ([^"]*)$/) do |page_number|
  click_link page_number
end

When("I click the number {int} View link") do |int|
  all("a", text: "View")[int - 1].click
end

When("I save a draft") do
  click_on "Save as draft"
end

When("I complete the form with the following fields:") do |table|
  fill_in_form_fields(table)
  click_save_and_continue
end

When("I fill the form with the following fields:") do |table|
  fill_in_form_fields(table)
end

def fill_in_form_fields(table)
  fields = table.hashes.first
  @title = fields.delete("title")
  organisation = Organisation.all.find { |org| org.name == fields.delete("organisation") }
  @instructions_to_publishers = fields.delete("instructions_to_publishers")
  @details = fields

  fill_in label_for_title(@schema.block_type), with: @title if @title.present?

  select_organisation(organisation) if organisation.present?

  fill_in "Instructions to publishers", with: @instructions_to_publishers if @instructions_to_publishers.present?

  fields.keys.each do |k|
    selector = "#edition_details_#{k}"
    field = find(selector)
    if field.tag_name == "select"
      select @details[k], from: field[:id]
    else
      fill_in field[:id], with: @details[k]
    end
  end
end

Then("the edition should have been created successfully") do
  edition = Edition.all.last

  assert_not_nil edition
  assert_not_nil edition.document

  assert_equal @title, edition.title if @title.present?
  assert_equal @instructions_to_publishers, edition.instructions_to_publishers if @instructions_to_publishers.present?

  @details.keys.each do |k|
    assert_equal edition.details[k], @details[k]
  end
end

And("I should be taken to the confirmation page for a published block") do
  edition = Edition.last

  assert_text I18n.t("edition.confirmation_page.updated.banner", block_type: edition.document.block_type.humanize)
  assert_text I18n.t("edition.confirmation_page.updated.detail")

  expect(page).to have_link(
    "View content block",
    href: document_path(
      edition.document,
    ),
  )
end

And("I should be taken to the confirmation page") do
  content_block = Edition.last
  confirmation_copy_presenter = ConfirmationCopyPresenter.new(content_block)

  assert_text confirmation_copy_presenter.for_panel
  assert_text confirmation_copy_presenter.for_paragraph

  expect(page).to have_link(
    "View content block",
    href: document_path(
      content_block.document,
    ),
  )
end

When("I click to view the content block") do
  click_link href: document_path(
    Edition.last.document,
  )
end

When("I should be taken to the scheduled confirmation page") do
  edition = Edition.last

  assert_text I18n.t(
    "edition.confirmation_page.scheduled.banner",
    block_type: "Pension",
    date: I18n.l(edition.scheduled_for_publication_at, format: :long_ordinal),
  ).squish
  assert_text I18n.t("edition.confirmation_page.scheduled.detail")

  expect(page).to have_link(
    "View content block",
    href: document_path(
      edition.document,
    ),
  )
end

Then("I should be taken back to the document page") do
  expect(page.current_url).to match(document_path(
                                      Edition.last.document,
                                    ))
end

Then("I am taken back to Content Block Manager home page") do
  assert_equal current_path, root_path
end

And("no draft Content Block Edition has been created") do
  assert_equal 0, Edition.where(state: "draft").count
end

And("no draft Content Block Document has been created") do
  assert_equal 0, Document.count
end

Then("I should see the details for all documents") do
  assert_text "Content Block Manager"

  Document.find_each do |document|
    should_show_summary_title_for_generic_content_block(
      document.title,
    )
  end
end

Then("I should see the details for all documents from {string}") do |organisation_name|
  organisation = Organisation.all.find { |org| org.name == organisation_name }
  Document.with_lead_organisation(organisation.id).each do |document|
    should_show_summary_title_for_generic_content_block(
      document.title,
    )
  end
end

Then("I should see the content block with title {string} returned") do |title|
  expect(page).to have_selector(".govuk-summary-card__title", text: title)
end

Then("I should see the content block listed") do
  expect(page).to have_selector(".govuk-summary-card__title", text: @pension_document.title)
end

Then("I should not see the content block listed") do
  expect(page).to_not have_selector(".govuk-summary-card__title", text: @pension_document.title)
end

Then("the content block should have the tag {string}") do |tag_text|
  within(".govuk-summary-card", text: /#{@pension_document.title}/) do
    expect(page).to have_selector(".govuk-tag", text: tag_text)
  end
end

Then("I should not see the content block with title {string} returned") do |title|
  expect(page).to_not have_selector(".govuk-summary-card__title", text: title)
end

When("I click to view the document") do
  click_link href: document_path(@content_block.document)
end

When("I click to view the document with title {string}") do |title|
  content_block = Edition.where(title:).first

  click_link href: document_path(content_block.document)
end

Then(/I should see the details for the (.+) content block/) do |block_type|
  @content_block ||= Edition.last
  expect(page).to have_selector("h1", text: @content_block.document.title)
  should_show_generic_content_block_details(@content_block.document.title, block_type, @organisation)
end

When("I click the first edit link") do
  click_link "Edit", match: :first
end

When("I click to edit the {string}") do |block_type|
  @action = "update"
  click_link "Edit #{block_type}", match: :first
end

When("I fill out the form") do
  change_details(object_type: @content_block.document.block_type)
end

When("I set all fields to blank") do
  fill_in "Title", with: ""
  fill_in "Description", with: ""
  select "", from: "edition[lead_organisation_id]"
  click_save_and_continue
end

Then("the edition should have been updated successfully") do
  block_type = @content_block.document.block_type

  case block_type
  when "pension"
    should_show_summary_card_for_pension_content_block(
      "Changed title",
      "New description",
      @organisation,
      "new context information",
    )
  when "tax"
    should_show_summary_card_for_tax_content_block(
      "Changed title",
      "New description",
      @organisation,
      "new context information",
    )
  when "time_period"
    should_show_summary_card_for_time_period_content_block(
      "Changed title",
      "Initial description",
      @organisation,
    )
  else
    should_show_summary_card_for_contact_content_block(
      "Changed title",
      "changed@example.com",
      @organisation,
      "new context information",
    )
  end

  # TODO: this can be removed once the summary list is referring to the Edition's title, not the Document title
  edition = Edition.all.last
  assert_equal "Changed title", edition.title
end

Then("I am asked to review my answers") do
  assert_text "Review contact"
end

Then("I am asked to review my answers for a {string}") do |block_type|
  assert_text "Review #{block_type}"
end

Then("I confirm I have checked the content") do
  check "has_checked_content"
end

When("I review and confirm I have checked the content") do
  review_and_confirm
end

When("I submit without confirming my details") do
  submit
end

When(/^I save and continue$/) do
  click_save_and_continue
end

Then(/^I choose to publish the change now$/) do
  @is_scheduled = false
  publish_now
end

When("I make the changes") do
  change_details
  click_save_and_continue
end

When("I am updating a content block") do
  update_content_block
  add_internal_note
  add_change_note
end

When("there is a block with a new edition created 2 days ago") do
  document = Document.last
  org = document.editions.first.lead_organisation
  document.editions.destroy_all

  document.editions = [
    create(:edition, :contact, document: document, lead_organisation_id: org.id, updated_at: 1.year.ago),
    create(:edition, :contact, document: document, lead_organisation_id: org.id, updated_at: 2.days.ago),
  ]
end

Then("the published state of the object should be shown") do
  visit document_path(@content_block.document)
  expect(page).to have_selector(".govuk-summary-list__key", text: "Status")
  expect(page).to have_selector(".govuk-summary-list__value", text: "Published")
end

Then("the draft state of the object should be shown") do
  expect(page).to have_selector(".govuk-summary-list__key", text: "Status")
  expect(page).to have_selector(".govuk-summary-list__value", text: "Draft completed")
end

Then("I should see the scheduled date on the object") do
  expect(page).to have_selector(".govuk-summary-list__key", text: "Status")
  expect(page).to have_selector(".govuk-summary-list__value", text: @future_date.to_fs(:long_ordinal_with_at).squish)
end

Then("I should see the scheduled date in the object's change history") do
  date_time = @future_date.to_fs(:long_ordinal_with_at).squish
  message = "Scheduled for publishing on #{date_time}"

  within ".timeline" do
    expect(page).to have_selector(".timeline__title", text: message)
  end
end

When("I continue after reviewing the links") do
  click_save_and_continue
end

When(/^I add a change note$/) do
  add_change_note
end

Then(/^I should see the object store's title in the header$/) do
  expect(page).to have_selector(".govuk-header__product-name", text: "Content Block Manager")
end

Then(/^I should see the object store's home page title$/) do
  expect(page).to have_title "Home - GOV.UK Content Block Manager"
end

And(/^I should see the object store's navigation$/) do
  expect(page).to have_selector("a.govuk-service-navigation__link[href='#{root_path}']", text: "Blocks")
end

And("I should see the object store's phase banner") do
  expect(page).to have_selector(".govuk-tag", text: "Beta")
  expect(page).to have_link("feedback-content-modelling@digital.cabinet-office.gov.uk", href: "mailto:feedback-content-modelling@digital.cabinet-office.gov.uk")
end

Then("I should still see the draft edition on the homepage") do
  within(".govuk-summary-card", text: @content_block.document.title) do
    Edition.draft.most_recent.details.values.each do |value|
      expect(page).to have_content(value)
    end
  end
end

Then(/^I should see the draft document$/) do
  expect(page).to have_content(@title)
end

When(/^I add an internal note$/) do
  add_internal_note
end

And(/^I click the back link$/) do
  click_on "Back"
end

And(/^I return to the homepage$/) do
  visit root_path
end

And(/^I click save$/) do
  click_button "Save"
end

When("the block {string} has been updated") do |title|
  document = Edition.find_by(title:).document
  document.latest_published_edition.updated_at = Time.zone.now
  document.latest_published_edition.save!
end

When("the block {string} has testing_artefact set to true") do |title|
  document = Edition.find_by(title:).document
  document.testing_artefact = true
  document.save!
end

Then("the block {string} should appear as the first item in the list") do |title|
  expect(find("div[data-testid='homepage-item-0']")).to have_content(title)
end

Then("I should see a title for the create flow") do
  within("h1") do
    assert_text I18n.t("edition.create.title", block_type: @schema.name.downcase)
  end
end

Then("I should see a tag containing {string}") do |string|
  expect(page).to have_selector(".govuk-tag", text: string)
end

When(/^I click the link to go to the delete page/) do
  click_on "Delete draft"
end

When(/^I click the button to delete/) do
  click_button "Delete"
end

Then("I see the warning that the pre-release features are enabled") do
  expect(page).to have_content("PRE-RELEASE FEATURES ENABLED")
end

Then("I do not see the warning that the pre-release features are enabled") do
  expect(page).to have_no_content("PRE-RELEASE FEATURES ENABLED")
end

Then("the block should have been sent to the Publishing API") do
  @edition ||= Edition.last

  payload = PublishingApi::ContentBlockPresenter.new(
    document_type: @schema.id,
    content_id_alias: @edition.document.content_id_alias,
    edition: @edition.reload,
  ).present

  expect(WebMock).to have_requested(:put, "#{PUBLISHING_API_V2_ENDPOINT}/content/#{@edition.document.content_id}")
                       .with(body: payload)
  expect(WebMock).to have_requested(:post, "#{PUBLISHING_API_V2_ENDPOINT}/content/#{@edition.document.content_id}/publish")
end

Then(/^I should see an error message indicating that the title is not unique$/) do
  expect(page).to have_content(I18n.t("activerecord.errors.models.edition.title.not_unique"))
end

Then(/^the duplicate title validation check will have been skipped$/) do
  expect(page).to_not have_content(I18n.t("activerecord.errors.models.edition.title.not_unique"))
end

Then(/^I see the "Accessibility statement" link in the footer$/) do
  expect(page).to have_link("Accessibility statement", href: accessibility_statement_path)
end

When(/^I click the "Accessibility statement" link$/) do
  click_link "Accessibility statement"
end

Then(/^I am on the accessibility statement page$/) do
  expect(page).to have_current_path(accessibility_statement_path)
end

When("I visit the Change Note page") do
  visit v2_document_edition_change_note_path(@document, @time_period_edition)
end

And(/^I see the heading "Accessibility statement"$/) do
  expect(page).to have_selector("h1", text: "Accessibility statement")
end
