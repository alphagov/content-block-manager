class EditionFormTestClass
  class << self
    def helper_method(method)
      @helper_methods ||= []
      @helper_methods << method
    end
  end

  include SchedulingValidator
  include I18n::Base

  attr_reader :params, :edition

  def initialize(edition, params)
    @edition = edition
    @params = params
  end

  def scheduled_for_publication_at_params
    {
      "scheduled_for_publication_at(1i)" => params["scheduled_for_publication_at(1i)"],
      "scheduled_for_publication_at(2i)" => params["scheduled_for_publication_at(2i)"],
      "scheduled_for_publication_at(3i)" => params["scheduled_for_publication_at(3i)"],
      "scheduled_for_publication_at(4i)" => params["scheduled_for_publication_at(4i)"],
      "scheduled_for_publication_at(5i)" => params["scheduled_for_publication_at(5i)"],
    }
  end
end

RSpec.describe EditionForm do
  def it_raises_a_validation_error(object, error_key)
    error = assert_raises ActiveRecord::RecordInvalid do
      object.validate_scheduled_edition
    end

    expect(error.record.errors.messages.count).to eq(1)
    expect(error.record.errors.full_messages.first).to eq(I18n.t("activerecord.errors.models.edition.attributes.#{error_key}"))
  end

  describe "#validate_scheduled_edition" do
    before do
      Timecop.freeze "2018-06-07"
    end

    let(:edition) { build(:edition, :pension) }
    let(:object) { EditionFormTestClass.new(edition, params) }

    context "when date params are valid" do
      let(:params) do
        {
          schedule_publishing: "schedule",
          "scheduled_for_publication_at(1i)" => "2024",
          "scheduled_for_publication_at(2i)" => "1",
          "scheduled_for_publication_at(3i)" => "11",
          "scheduled_for_publication_at(4i)" => "11",
          "scheduled_for_publication_at(5i)" => "22",
        }
      end

      it "does not raise a validation error" do
        assert_nothing_raised do
          object.validate_scheduled_edition
        end
      end
    end

    context "when schedule_publishing is blank" do
      let(:params) do
        {
          schedule_publishing: "",
        }
      end

      it "raises a validation error" do
        it_raises_a_validation_error(object, "schedule_publishing.blank")
      end
    end

    context "when date and time params are missing" do
      let(:params) do
        {
          schedule_publishing: "schedule",
          "scheduled_for_publication_at(1i)" => "",
          "scheduled_for_publication_at(2i)" => "",
          "scheduled_for_publication_at(3i)" => "",
          "scheduled_for_publication_at(4i)" => "",
          "scheduled_for_publication_at(5i)" => "",
        }
      end

      it "raises a validation error" do
        it_raises_a_validation_error(object, "scheduled_for_publication_at.blank")
      end
    end

    context "when time params are missing" do
      let(:params) do
        {
          schedule_publishing: "schedule",
          "scheduled_for_publication_at(1i)" => "2024",
          "scheduled_for_publication_at(2i)" => "1",
          "scheduled_for_publication_at(3i)" => "11",
          "scheduled_for_publication_at(4i)" => "",
          "scheduled_for_publication_at(5i)" => "",
        }
      end

      it "raises a validation error" do
        it_raises_a_validation_error(object, "scheduled_for_publication_at.time.blank")
      end
    end

    context "when date params are missing" do
      let(:params) do
        {
          schedule_publishing: "schedule",
          "scheduled_for_publication_at(1i)" => "",
          "scheduled_for_publication_at(2i)" => "",
          "scheduled_for_publication_at(3i)" => "",
          "scheduled_for_publication_at(4i)" => "11",
          "scheduled_for_publication_at(5i)" => "22",
        }
      end

      it "raises a validation error" do
        it_raises_a_validation_error(object, "scheduled_for_publication_at.date.blank")
      end
    end

    context "when any datetime params are missing" do
      let(:params) do
        {
          schedule_publishing: "schedule",
          "scheduled_for_publication_at(1i)" => "2024",
          "scheduled_for_publication_at(2i)" => "",
          "scheduled_for_publication_at(3i)" => "",
          "scheduled_for_publication_at(4i)" => "11",
          "scheduled_for_publication_at(5i)" => "",
        }
      end

      it "raises a validation error" do
        it_raises_a_validation_error(object, "scheduled_for_publication_at.invalid_date")
      end
    end

    context "when the date params are invalid" do
      let(:params) do
        {
          schedule_publishing: "schedule",
          "scheduled_for_publication_at(1i)" => "2024",
          "scheduled_for_publication_at(2i)" => "ssss",
          "scheduled_for_publication_at(3i)" => "dddd",
          "scheduled_for_publication_at(4i)" => "11",
          "scheduled_for_publication_at(5i)" => "11",
        }
      end

      it "raises a validation error" do
        it_raises_a_validation_error(object, "scheduled_for_publication_at.invalid_date")
      end
    end

    context "when date params are in the past" do
      let(:params) do
        {
          schedule_publishing: "schedule",
          "scheduled_for_publication_at(1i)" => "1900",
          "scheduled_for_publication_at(2i)" => "1",
          "scheduled_for_publication_at(3i)" => "11",
          "scheduled_for_publication_at(4i)" => "11",
          "scheduled_for_publication_at(5i)" => "22",
        }
      end

      it "does not raise a validation error" do
        it_raises_a_validation_error(object, "scheduled_for_publication_at.future_date")
      end
    end
  end
end
