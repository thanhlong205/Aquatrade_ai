import api from '../services/api';

const LISTING_IMAGE_FOLDER = 'aquatrade/listings';
const MAX_IMAGE_BYTES = 10 * 1024 * 1024;

export const uploadListingImageToCloudinary = async (file) => {
  if (!file?.type?.startsWith('image/')) {
    throw new Error('Vui lòng chọn file ảnh hợp lệ.');
  }
  if (file.size > MAX_IMAGE_BYTES) {
    throw new Error('Ảnh không được lớn hơn 10 MB.');
  }

  const signatureResponse = await api.get('/media/listing-image-upload-signature');
  const signatureData = signatureResponse.data?.data;
  if (!signatureData?.signature || !signatureData?.timestamp) {
    throw new Error('Backend chưa cấp được chữ ký tải ảnh lên Cloudinary.');
  }

  const formData = new FormData();
  formData.append('file', file);
  formData.append('api_key', signatureData.apiKey);
  formData.append('timestamp', signatureData.timestamp);
  formData.append('signature', signatureData.signature);
  formData.append('upload_preset', signatureData.uploadPreset);
  formData.append('folder', LISTING_IMAGE_FOLDER);

  const uploadResponse = await fetch(
    `https://api.cloudinary.com/v1_1/${signatureData.cloudName}/image/upload`,
    { method: 'POST', body: formData }
  );
  const uploadData = await uploadResponse.json();
  if (!uploadResponse.ok) {
    throw new Error(uploadData?.error?.message || 'Tải ảnh lên Cloudinary thất bại.');
  }

  return {
    secureUrl: uploadData.secure_url,
    publicId: uploadData.public_id,
  };
};
