# IaC snippets — ALB HTTPS listener with hybrid PQ TLS

The one line that matters: **the security policy must be set explicitly**.
Console-created HTTPS listeners default to
`ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`, but CLI / CloudFormation / CDK /
Terraform-created listeners default to `ELBSecurityPolicy-2016-08` — no PQ.

Recommended rollout policy: `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`
(hybrid `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024` on TLS 1.3;
TLS 1.2 clients keep classical key exchange).

## AWS CLI

```bash
aws elbv2 create-listener \
  --load-balancer-arn "$ALB_ARN" \
  --protocol HTTPS --port 443 \
  --ssl-policy ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09 \
  --certificates CertificateArn="$CERT_ARN" \
  --default-actions '[{"Type":"fixed-response","FixedResponseConfig":{"StatusCode":"200","ContentType":"text/plain","MessageBody":"ok"}}]'

# or update an existing listener in place (no downtime; new policy applies to new connections):
aws elbv2 modify-listener \
  --listener-arn "$LISTENER_ARN" \
  --ssl-policy ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09
```

## CloudFormation

```yaml
HttpsListener:
  Type: AWS::ElasticLoadBalancingV2::Listener
  Properties:
    LoadBalancerArn: !Ref Alb
    Port: 443
    Protocol: HTTPS
    SslPolicy: ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09   # explicit — CFN default is 2016-08
    Certificates:
      - CertificateArn: !Ref Certificate
    DefaultActions:
      - Type: fixed-response
        FixedResponseConfig:
          StatusCode: "200"
          ContentType: text/plain
          MessageBody: ok
```

## Terraform

```hcl
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"  # explicit — provider default is 2016-08
  certificate_arn   = aws_acm_certificate.this.arn

  default_action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      message_body = "ok"
      status_code  = "200"
    }
  }
}
```

## Verify what actually got applied

```bash
# policy on the listener
aws elbv2 describe-listeners --listener-arns "$LISTENER_ARN" \
  --query 'Listeners[0].SslPolicy' --output text

# negotiated group, from a client with OpenSSL 3.5+
host=your.alb.dns.name
openssl s_client -connect "$host:443" -servername "$host" \
  -tls1_3 -groups X25519MLKEM768 -brief </dev/null
# expect: Negotiated TLS1.3 group: X25519MLKEM768
```

## Enable connection logs (for measurement)

```bash
aws elbv2 modify-load-balancer-attributes --load-balancer-arn "$ALB_ARN" \
  --attributes Key=connection_logs.s3.enabled,Value=true \
               Key=connection_logs.s3.bucket,Value="$LOG_BUCKET" \
               Key=connection_logs.s3.prefix,Value=conn
```

Bucket must allow `logdelivery.elasticloadbalancing.amazonaws.com` (PutObject
on `PREFIX/AWSLogs/ACCOUNT_ID/*`, GetBucketAcl on the bucket) — see
`scripts/setup-logging.sh` for a complete, working bucket policy.

Field reference for the delivered logs: `tls_protocol` = field 5,
`tls_handshake_latency` = field 7, `tls_keyexchange` = field 13.

## Notes

- ALBs do not support *custom* security policies — use AWS's named policies.
- Backend (ALB→target) policy is derived, not selectable: a PQ listener policy
  implies backend policy `ELBSecurityPolicy-TLS13-1-0-PQ-2025-09`.
- Availability of a named policy per region: `aws elbv2 describe-ssl-policies
  --names ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`.
