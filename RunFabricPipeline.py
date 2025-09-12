import requests

tenant_id = "0ed11b7c-74bd-478f-8a21-38a7f2e78a5e"
client_id = "6293b109-96d5-4ae8-9f8f-6d8cedeb0eda"
client_secret = ""
workspace_id = ""
notebook_id = "126aca8f-5523-4f55-810f-b95c8c979c38"
pipeline_id = "7a722ac6-77a5-4044-8229-28783fb3bb2f"

# 1. Get token
token_url = f"https://login.microsoftonline.com/{tenant_id}/oauth2/v2.0/token"
data = {
    "client_id": client_id,
    "client_secret": client_secret,
    "grant_type": "client_credentials",
    "scope": "https://api.fabric.microsoft.com/.default"
}
token_response = requests.post(token_url, data=data)
access_token = token_response.json()["access_token"]

# print(token_response.json())

# 2. Trigger pipeline
# url = f"https://api.fabric.microsoft.com/v1/workspaces/{workspace_id}/dataPipelines/{pipeline_id}"
url = f"https://api.fabric.microsoft.com/v1/workspaces/{workspace_id}/items/{pipeline_id}/jobs/instances?jobType=Pipeline"
headers = {
    "Authorization": f"Bearer {access_token}",
    "Content-Type": "application/json"
}
response = requests.post(url, headers=headers)
# print(response.json())
