# AWS SNS Token Usage

Infrastruttura Terraform per gestire il totalTokenUsage di OpenAI tramite SNS, Lambda e DynamoDB.

## Architettura

1. **SNS Topic** (`totalTokenUsage`) - riceve numeri da pubblicare
2. **Lambda Write** - validazione e scrittura su DynamoDB (trigger: SNS)
3. **DynamoDB Table** (`totalTokenUsage`) - memorizzazione dati
4. **Lambda Read** - lettura dati da DynamoDB (trigger: API Gateway)
5. **API Gateway** - endpoint REST con autenticazione x-api-key

## Deploy

### Prerequisiti
- AWS CLI configurato
- Terraform installato

### Comandi

```bash
# Inizializzare Terraform
terraform init

# Verificare il piano
terraform plan

# Applicare la configurazione
terraform apply

# Ottenere gli output (endpoint e API key)
terraform output api_endpoint
terraform output -raw api_key
```

## Utilizzo

### Inviare un numero via SNS

```bash
aws sns publish \
  --topic-arn <SNS_TOPIC_ARN> \
  --message "12345" \
  --region eu-central-2
```

### Leggere il numero via API Gateway

```bash
curl -X GET \
  -H "x-api-key: <YOUR_API_KEY>" \
  <API_ENDPOINT>
```

Esempio:
```bash
curl -X GET \
  -H "x-api-key: abc123xyz..." \
  https://xxxxxxxxxx.execute-api.eu-central-2.amazonaws.com/prod/totalTokenUsage
```

## Outputs

Dopo il deploy, Terraform fornirà:
- `api_endpoint` - URL completo per la GET request
- `api_key` - Chiave API per il header x-api-key
- `sns_topic_arn` - ARN del topic SNS

## Risorse Create

- SNS Topic: `totalTokenUsage`
- DynamoDB Table: `totalTokenUsage`
- Lambda Functions: `totalTokenUsage_write`, `totalTokenUsage_read`
- API Gateway: `totalTokenUsageAPI`
- IAM Roles e Policies per le Lambda
