require "rails_helper"

RSpec.describe Media::UploadService do
  let(:owner) { double(id: BSON::ObjectId.new, persisted?: true) }
  let(:tempfile) { double(path: "upload.png", rewind: 0) }
  let(:file) do
    double(
      tempfile: tempfile,
      size: 128,
      original_filename: "photo.png"
    )
  end

  before do
    allow(Marcel::MimeType).to receive(:for).and_return("image/png")
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("CLOUDINARY_URL").and_return(nil)
  end

  it "rejects an upload when Cloudinary is not configured" do
    result = described_class.call(file: file, owner: owner, purpose: "profile_image")

    expect(result).not_to be_success
    expect(result.code).to eq(:cloudinary_not_configured)
  end

  it "rejects content that is not actually an allowed image" do
    allow(Marcel::MimeType).to receive(:for).and_return("text/plain")

    result = described_class.call(file: file, owner: owner, purpose: "profile_image")

    expect(result).not_to be_success
    expect(result.code).to eq(:invalid_content_type)
  end

  it "rejects images above the configured size limit before uploading" do
    oversized_file = double(tempfile: tempfile, size: described_class::MAX_FILE_SIZE + 1)

    result = described_class.call(file: oversized_file, owner: owner, purpose: "profile_image")

    expect(result).not_to be_success
    expect(result.code).to eq(:file_too_large)
  end

  it "stores a successful upload under its owner and purpose" do
    asset = double(id: BSON::ObjectId.new, secure_url: "https://res.cloudinary.com/demo/image/upload/profile.png", purpose: "profile_image")
    allow(ENV).to receive(:fetch).with("CLOUDINARY_URL").and_return("configured-for-spec")
    allow(ENV).to receive(:[]).with("CLOUDINARY_URL").and_return("configured-for-spec")
    allow(Cloudinary).to receive(:config_from_url)
    allow(Cloudinary::Uploader).to receive(:upload).and_return(
      "public_id" => "nexora/profile_image/#{owner.id}/profile",
      "secure_url" => asset.secure_url,
      "format" => "png",
      "bytes" => 128
    )
    expect(MediaAsset).to receive(:create!).with(
      user: owner,
      purpose: "profile_image",
      public_id: "nexora/profile_image/#{owner.id}/profile",
      secure_url: asset.secure_url,
      resource_type: "image",
      format: "png",
      bytes: 128,
      width: nil,
      height: nil
    ).and_return(asset)

    result = described_class.call(file: file, owner: owner, purpose: "profile_image")

    expect(result).to be_success
    expect(result.asset).to eq(asset)
  end

  it "deletes only an image owned by the requesting account" do
    asset = double(persisted?: true, user_id: BSON::ObjectId.new, id: BSON::ObjectId.new)
    allow(owner).to receive(:role).and_return("participant")
    result = described_class.destroy(asset: asset, owner: owner)

    expect(result).not_to be_success
    expect(result.code).to eq(:forbidden)
  end

  it "removes an owned media record after Cloudinary confirms deletion" do
    asset = double(persisted?: true, user_id: owner.id, id: BSON::ObjectId.new, purpose: "profile_image", resource_type: "image", public_id: "nexora/profile_image/photo")
    allow(ENV).to receive(:[]).with("CLOUDINARY_URL").and_return("configured-for-spec")
    allow(ENV).to receive(:fetch).with("CLOUDINARY_URL").and_return("configured-for-spec")
    allow(Cloudinary).to receive(:config_from_url)
    expect(Cloudinary::Uploader).to receive(:destroy).with(asset.public_id, resource_type: "image", type: "upload", invalidate: true)
      .and_return("result" => "ok")
    expect(asset).to receive(:destroy!)

    result = described_class.destroy(asset: asset, owner: owner)

    expect(result).to be_success
  end
end
