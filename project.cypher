/* 
Healthcare Knowledge Graph Demo (Neo4j / Cypher)
Topic: Patient-specific Drug-Drug Interaction (DDI) and Contraindication Alerts
Author: Ozge Kacmaz
Version: 1.0

This script creates:
- Fact layer: Patient, Disease, Drug + patient facts (HAS_DISEASE, TAKES_DRUG)
- Knowledge layer: drug-drug interactions (INTERACTS_WITH) + drug-disease contraindications (CONTRAINDICATED_IN)
- Inference layer: DDI_RISK and CONTRA_ALERT edges (rule-based reasoning)

Run order:
1) Optional cleanup
2) Constraints
3) Create nodes
4) Create facts
5) Create knowledge edges
6) Make DDI symmetric
7) Reasoning: symmetric DDI_RISK
8) Reasoning: CONTRA_ALERT
9) Validation queries (table and graph)
*/

/* =========================
   0) OPTIONAL CLEANUP
   =========================
   If you want a clean environment, run this block ONCE.
   Comment out if you want to preserve existing data in the database.
*/
MATCH (n)
DETACH DELETE n;

/* =========================
   1) CONSTRAINTS (recommended)
   ========================= */
CREATE CONSTRAINT patient_name_unique IF NOT EXISTS
FOR (p:Patient)
REQUIRE p.name IS UNIQUE;

CREATE CONSTRAINT disease_name_unique IF NOT EXISTS
FOR (d:Disease)
REQUIRE d.name IS UNIQUE;

CREATE CONSTRAINT drug_name_unique IF NOT EXISTS
FOR (d:Drug)
REQUIRE d.name IS UNIQUE;

/* =========================
   2) CREATE NODES
   ========================= */
MERGE (p:Patient {name: "Ahmet"})
  ON CREATE SET p.createdAt = datetime();

MERGE (hd:Disease {name: "Heart Disease"});
MERGE (cv:Disease {name: "Covid"});
MERGE (ht:Disease {name: "Hypertension"});

MERGE (a:Drug {name: "Drug A"});
MERGE (b:Drug {name: "Drug B"});
MERGE (c:Drug {name: "Drug C"});

/* =========================
   3) FACT LAYER: PATIENT FACTS
   ========================= */
MATCH (p:Patient {name:"Ahmet"})
MATCH (hd:Disease {name:"Heart Disease"})
MATCH (cv:Disease {name:"Covid"})
MATCH (ht:Disease {name:"Hypertension"})
MERGE (p)-[:HAS_DISEASE]->(hd)
MERGE (p)-[:HAS_DISEASE]->(cv)
MERGE (p)-[:HAS_DISEASE]->(ht);

MATCH (p:Patient {name:"Ahmet"})
MATCH (a:Drug {name:"Drug A"})
MATCH (b:Drug {name:"Drug B"})
MATCH (c:Drug {name:"Drug C"})
MERGE (p)-[:TAKES_DRUG {dose:"10mg"}]->(a)
MERGE (p)-[:TAKES_DRUG {dose:"5mg"}]->(b)
MERGE (p)-[:TAKES_DRUG {dose:"20mg"}]->(c);

/* =========================
   4) KNOWLEDGE LAYER: DDI (DIRECTED INITIAL)
   ========================= */
MATCH (a:Drug {name:"Drug A"})
MATCH (b:Drug {name:"Drug B"})
MATCH (c:Drug {name:"Drug C"})
MERGE (a)-[:INTERACTS_WITH {
  severity:"HIGH",
  mechanism:"QT prolongation",
  source:"DemoKnowledgeBase"
}]->(b)
MERGE (b)-[:INTERACTS_WITH {
  severity:"MODERATE",
  mechanism:"CYP inhibition",
  source:"DemoKnowledgeBase"
}]->(c);

/* =========================
   5) KNOWLEDGE LAYER: DRUG–DISEASE CONTRAINDICATION
   ========================= */
MATCH (a:Drug {name:"Drug A"})
MATCH (hd:Disease {name:"Heart Disease"})
MERGE (a)-[:CONTRAINDICATED_IN {
  severity:"HIGH",
  reason:"increases cardiac risk",
  source:"DemoKnowledgeBase"
}]->(hd);

/* =========================
   6) MAKE INTERACTS_WITH SYMMETRIC
   ========================= */
MATCH (d1:Drug)-[i:INTERACTS_WITH]->(d2:Drug)
MERGE (d2)-[j:INTERACTS_WITH]->(d1)
ON CREATE SET
  j.severity  = i.severity,
  j.mechanism = i.mechanism,
  j.source    = i.source;

/* =========================
   7) REASONING: SYMMETRIC DDI_RISK
   Rule:
   If patient takes d1 and d2, and d1 interacts with d2, then create DDI_RISK for both d1 and d2.
   ========================= */

/* cleanup old inferred DDI_RISK edges (safe to run repeatedly) */
MATCH (:Patient)-[r:DDI_RISK]->(:Drug)
DELETE r;

MATCH (p:Patient {name:"Ahmet"})-[:TAKES_DRUG]->(d1:Drug)
MATCH (p)-[:TAKES_DRUG]->(d2:Drug)
WHERE id(d1) < id(d2)
MATCH (d1)-[i:INTERACTS_WITH]-(d2)

/* risk for d1 */
MERGE (p)-[r1:DDI_RISK {with:d2.name}]->(d1)
SET r1.severity  = i.severity,
    r1.mechanism = i.mechanism,
    r1.source    = i.source,
    r1.rule      = "SYMMETRIC_DDI: takes(d1,d2) AND interacts(d1,d2) => risk(d1)";

/* risk for d2 */
MERGE (p)-[r2:DDI_RISK {with:d1.name}]->(d2)
SET r2.severity  = i.severity,
    r2.mechanism = i.mechanism,
    r2.source    = i.source,
    r2.rule      = "SYMMETRIC_DDI: takes(d1,d2) AND interacts(d1,d2) => risk(d2)";

/* =========================
   8) REASONING: CONTRA_ALERT
   Rule:
   If patient has disease and takes a drug contraindicated in that disease, then create CONTRA_ALERT.
   ========================= */

/* cleanup old inferred alerts */
MATCH (:Patient)-[r:CONTRA_ALERT]->(:Drug)
DELETE r;

MATCH (p:Patient {name:"Ahmet"})-[:HAS_DISEASE]->(dis:Disease)
MATCH (p)-[:TAKES_DRUG]->(drug:Drug)
MATCH (drug)-[x:CONTRAINDICATED_IN]->(dis)
MERGE (p)-[a:CONTRA_ALERT]->(drug)
SET a.disease  = dis.name,
    a.severity = x.severity,
    a.reason   = x.reason,
    a.source   = x.source,
    a.rule     = "CONTRA: hasDisease(dis) AND takesDrug(drug) AND contraindicated(drug,dis) => alert";

/* =========================
   9) VALIDATION QUERIES (run in Browser as needed)
   ========================= */

/* 9.1 Patient profile (table) */
MATCH (p:Patient {name:"Ahmet"})
OPTIONAL MATCH (p)-[:HAS_DISEASE]->(d:Disease)
OPTIONAL MATCH (p)-[:TAKES_DRUG]->(dr:Drug)
RETURN p.name AS Patient,
       collect(DISTINCT d.name) AS Diseases,
       collect(DISTINCT dr.name) AS Drugs;

/* 9.2 DDI knowledge (table) */
MATCH (d1:Drug)-[i:INTERACTS_WITH]->(d2:Drug)
RETURN d1.name AS Drug1,
       d2.name AS Drug2,
       i.severity AS Severity,
       i.mechanism AS Mechanism,
       i.source AS Source
ORDER BY Drug1, Drug2;

/* 9.3 Patient-specific DDI risks (table) */
MATCH (p:Patient {name:"Ahmet"})-[r:DDI_RISK]->(d:Drug)
RETURN p.name AS Patient,
       d.name AS Drug,
       r.with AS InteractsWith,
       r.severity AS Severity,
       r.mechanism AS Mechanism,
       r.rule AS Rule
ORDER BY Drug, InteractsWith;

/* 9.4 Contraindication knowledge (table) */
MATCH (drug:Drug)-[x:CONTRAINDICATED_IN]->(dis:Disease)
RETURN drug.name AS Drug,
       dis.name AS Disease,
       x.severity AS Severity,
       x.reason AS Reason,
       x.source AS Source;

/* 9.5 Patient-specific contraindication alerts (table) */
MATCH (p:Patient {name:"Ahmet"})-[a:CONTRA_ALERT]->(d:Drug)
RETURN p.name AS Patient,
       d.name AS Drug,
       a.disease AS Disease,
       a.severity AS Severity,
       a.reason AS Reason,
       a.rule AS Rule;

/* 9.6 Full demo graph (facts + knowledge + inference) */
MATCH (p:Patient {name:"Ahmet"})
OPTIONAL MATCH (p)-[hd:HAS_DISEASE]->(dis:Disease)
OPTIONAL MATCH (p)-[td:TAKES_DRUG]->(dr:Drug)
OPTIONAL MATCH (dr)-[ddi:INTERACTS_WITH]->(dr2:Drug)
OPTIONAL MATCH (p)-[risk:DDI_RISK]->(rd:Drug)
OPTIONAL MATCH (dr)-[con:CONTRAINDICATED_IN]->(cd:Disease)
OPTIONAL MATCH (p)-[alert:CONTRA_ALERT]->(ad:Drug)
RETURN p,
       hd, dis,
       td, dr,
       ddi, dr2,
       risk, rd,
       con, cd,
       alert, ad;