# Image model training

This project has a small demo image classifier for product photos. It is not a
large neural network yet, but it gives the backend a real train/predict flow and
can be replaced later with CNN/YOLO without changing the API.

## Dataset folders

Put product photos into these folders:

- `backend/ml/image_dataset/working_console`
- `backend/ml/image_dataset/shell_only`
- `backend/ml/image_dataset/damaged`
- `backend/ml/image_dataset/suspicious`

Use `.jpg`, `.jpeg`, `.png`, or `.webp`.

Recommended minimum for a defense demo: 20-30 images per class. The absolute
minimum is 3 images per class, but quality will be weak.

## Train

From `backend` run:

```powershell
pip install -r requirements.txt
python ml/train_image_model.py
```

The script saves the model here:

```text
backend/ml/model/image_model.pkl
```

## Use in the app

After training, start the backend and add a product through the admin app with a
photo. The backend will:

1. save the uploaded photo into `backend/uploads`;
2. run text analysis;
3. run image analysis;
4. combine both statuses into the final risk result;
5. save the analyzed product into MongoDB so it appears in the mobile app.

If the model is not trained yet, the API still works and returns
`image_status: not_checked`.
