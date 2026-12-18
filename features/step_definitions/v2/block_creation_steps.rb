Given("the following time period content blocks have been drafted:") do |table|
  table.hashes.each do |row|
    organisation = Organisation.all.find { |org| org.name == row["Organisation"] }
    updated_at = row["Updated at"].present? ? Date.parse(row["Updated at"]) : Time.zone.now

    document = V2::Document.create!(
      block_type: "time_period",
      updated_at: updated_at,
    )

    create(
      :v2_time_period_edition,
      document: document,
      title: row["Time period name"],
      description: row["Description"],
      lead_organisation_id: organisation.id,
      creator: build(:user),
      created_at: updated_at,
      updated_at: updated_at,
    )
  end
end

Given("the following time period content block has been published:") do |table|
  table.hashes.each do |row|
    organisation = Organisation.all.first

    @document = V2::Document.create!(
      block_type: "time_period",
    )

    @edition = create(
      :v2_time_period_edition,
      document: @document,
      creator: build(:user),
      lead_organisation_id: organisation.id,
      date_range: FactoryBot.build(
        :v2_time_period_date_range,
        start: row["Start date"],
        end: row["End date"],
      ),
    )

    @edition.publish!
  end
end

When("I fill in {string} date with {string}, {string}, {string}") do |field_label, day, month, year|
  param_key = field_label.parameterize(separator: "_")

  fill_in "#{param_key}[3i]", with: day
  fill_in "#{param_key}[2i]", with: month
  fill_in "#{param_key}[1i]", with: year
end

Given("{int} time period content blocks exist") do |count|
  V2::Document.destroy_all

  organisation = Organisation.all.first

  count.times do |i|
    document = V2::Document.create!(block_type: "time_period")
    create(
      :v2_time_period_edition,
      document: document,
      title: "Content Block #{i + 1}",
      lead_organisation_id: organisation.id,
      creator: build(:user),
    )
  end
end

Then("I should see {int} content block(s)") do |expected_count|
  expect(page).to have_css("[data-testid^='homepage-item-']", count: expected_count)
end

Given(/^a content block exists with title "([^"]*)" created (\d+) (day|days|hour|hours) ago$/) do |title, amount, unit|
  time_ago = amount.to_i.public_send(unit).ago
  organisation = Organisation.all.first

  document = V2::Document.create!(block_type: "time_period")

  create(
    :v2_time_period_edition,
    document: document,
    title: title,
    lead_organisation_id: organisation.id,
    creator: build(:user),
    created_at: time_ago,
  )
end

Then("I should see {string} listed before {string}") do |first_item, second_item|
  expect(page).to have_css("[data-testid='homepage-item-0']", text: first_item)
  expect(page).to have_css("[data-testid='homepage-item-1']", text: second_item)
end

Then("I should not see {string}") do |content|
  expect(page).to have_no_content(content)
end

When("I fill the date range details incorrectly") do
  start_date = 2.days.before(Time.zone.now)
  end_date = 10.days.before(Time.zone.now)

  fill_in "edition[date_range_attributes][start(3i)]", with: start_date.day
  fill_in "edition[date_range_attributes][start(2i)]", with: start_date.month
  fill_in "edition[date_range_attributes][start(1i)]", with: start_date.year

  fill_in "edition[date_range_attributes][end(3i)]", with: end_date.day
  fill_in "edition[date_range_attributes][end(2i)]", with: end_date.month
  fill_in "edition[date_range_attributes][end(1i)]", with: end_date.year
end

And("I fill the date range details correctly") do
  start_date = 10.days.before(Time.zone.now)
  end_date = 2.days.before(Time.zone.now)

  fill_in "edition[date_range_attributes][start(3i)]", with: start_date.day
  fill_in "edition[date_range_attributes][start(2i)]", with: start_date.month
  fill_in "edition[date_range_attributes][start(1i)]", with: start_date.year

  fill_in "edition[date_range_attributes][end(3i)]", with: end_date.day
  fill_in "edition[date_range_attributes][end(2i)]", with: end_date.month
  fill_in "edition[date_range_attributes][end(1i)]", with: end_date.year
end

Then("I see errors telling me to enter values") do
  expect(page).to have_content("Enter a start date")
  expect(page).to have_content("Enter an end date")
end

And("I continue to the date range page") do
  click_button("Save and continue")

  edition = V2::TimePeriodEdition.last

  expect(current_path).to eq(edit_v2_time_period_document_edition_date_range_path(
                               edition.document,
                               edition,
                             ))
end

Then("I see the pre publication review page") do
  edition = V2::TimePeriodEdition.last
  expect(current_path).to eq(v2_document_edition_pre_publication_review_path(
                               edition.document,
                               edition,
                             ))
  expect(page).to have_content("Review time period")
end

Then("I see the pension pre publication review page") do
  edition = V2::PensionEdition.last
  expect(current_path).to eq(v2_document_edition_pre_publication_review_path(
                               edition.document,
                               edition,
                             ))
  expect(page).to have_content("Review pension")
end

Then("I see the internal note page") do
  edition = V2::TimePeriodEdition.last
  expect(current_path).to eq(v2_document_edition_internal_note_path(
                               edition.document,
                               edition,
                             ))
  expect(page).to have_content("Add an internal note")
end

Then("I see the change note page") do
  edition = V2::TimePeriodEdition.last
  expect(current_path).to eq(v2_document_edition_change_note_path(
                               edition.document,
                               edition,
                             ))
  expect(page).to have_content("Do you need to tell users the content has changed?")
end

And("I see the existing internal note") do
  expect(page).to have_content("Internal note to GDS editors")
end

Then("I fill out the internal note page") do
  fill_in "edition[internal_change_note]", with: "Internal note to GDS editors"
end

Then("I remove the internal note") do
  fill_in "edition[internal_change_note]", with: ""
end

Then("I select that I am making a major change") do
  choose "Yes - information has changed"
end

Then("I select that I am making a minor change") do
  choose "No, I made minor edits only"
end

Then("I fill out the change note textarea") do
  fill_in "edition[change_note]", with: "Change note for external users"
end

Then("I update the change note") do
  fill_in "edition[change_note]", with: "Updated change note"
end

And("I see the existing change note") do
  expect(page).to have_content("Change note for external users")
end

And("I see the updated change note") do
  expect(page).to have_content("Updated change note")
end

Given("I am on the edit date range page") do
  edition = V2::TimePeriodEdition.last
  visit edit_v2_time_period_document_edition_date_range_path(edition.document, edition)
end

Then("I see the edit date range page") do
  within "h1" do
    expect(page).to have_content("Edit time period block")
  end
end

Then("I see the edit {string} metadata page") do |block_type|
  within "h1" do
    expect(page).to have_content("Edit #{block_type}")
  end
end

And("I fill in the pension amount form correctly") do
  fill_in "edition[pension_amount_attributes][amount]", with: "145.30"
  select("a month")
end

When("I try to update the title") do
  @updated_title = "Revised edition title"
  fill_in "edition[title]", with: @updated_title
  click_button("Save and continue")
end
