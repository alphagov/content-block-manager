Then("I see the content block list page") do
  expect(page).to have_content("Content Block Manager (v2)")
  expect(page).to have_content("Content Block Manager (v2)")
end

Then("I am returned to the V2 index page") do
  expect(current_path).to eq(v2_documents_path)
end

Then("I click the View link for {string}") do |document_title|
  within(".govuk-summary-card__title-wrapper", text: document_title) do
    click_link "View"
  end
end

Then("I see the Show page for {string}") do |document_title|
  should_see_title_of_document_contains(document_title)
end

Given("a {string} document in the {string} state exists") do |type, state|
  create_document_with_state(state:, type:)
end

And("that document has a previous published edition") do
  create_previous_published_edition
end

When("I visit that document") do
  visit v2_document_path(@document)
end

Then("I see the document metadata for the {string} {string} document") do |state, type|
  should_see_title_of_document_contains(type)
  should_see_status_of_document(state)
  should_see_block_type_of_document(type)
end

Then("I have the ability to create a new draft edition for the document") do
  should_see_document_button("Edit #{@document.block_type.humanize.downcase}", href: new_v2_time_period_document_edition_path(@document))
end

And("I click the link to Edit Time Period") do
  click_link("Edit #{@document.block_type.humanize.downcase}")
end

Then("I have the ability to edit the draft edition") do
  button_text = @edition.state == "draft" ? I18n.t("v2.document.show.buttons.finalised_in_draft") : I18n.t("v2.document.show.buttons.finalised_not_in_draft")
  should_see_document_button(button_text, href: edit_v2_time_period_document_edition_path(@document, @document.most_recent_edition))
end

And("I have the ability to view the current published edition") do
  should_see_document_link(I18n.t("v2.document.show.links.published_edition"))
end

And("I follow the link to create a new content block") do
  click_link("Create content block")
end

And("I visit the content block list page") do
  visit v2_documents_path
end

And("I select {string}") do |block_type|
  choose block_type
end

Then("I see the select content block type page") do
  within "h1" do
    expect(page).to have_content("Select a content block")
  end
end

Then("I see an error telling me to select a block type") do
  expect(page).to have_content("Select a content block")
end

And("I see the default block for the document") do
  within ".gem-c-summary-card[title='Default block']" do
    expect(page).to have_text("27 March 2026 to 27 October 2026")
    find("a", text: "Copy code").click
    expect(page).to have_content(
      @edition.document.embed_code,
    )
  end
end

And("I see the rollup data for the document") do
  within ".rollup-details" do
    expect(page).to have_content("Locations")
    expect(page).to have_content("Instance")
    expect(page).to have_content("Views")
    expect(page).to have_content("Organisations")
  end
end

And("I see the places the content block is used") do
  within ".app-c-host-editions-table" do
    expect(page).to have_content("Places this content block is used")
  end
end

And("I see the time period created event on the timeline") do
  expect(page).to have_selector(".timeline__title", text: "Time period created")
  expect(page).to have_selector(".timeline__byline", text: "by #{@user.name}")
end

Then("I see that the internal note is present on the timeline") do
  within(".timeline__note--internal") do
    expect(page).to have_selector(".timeline__title", text: "Internal note")
    expect(page).to have_selector(".govuk-body", text: "Internal note to GDS editors")
  end
end

And("I click the link to complete the draft") do
  click_link("Complete draft")
end
