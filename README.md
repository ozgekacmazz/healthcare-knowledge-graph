Healthcare Knowledge Graph: Drug-Drug Interaction and Contraindication Reasoning

Overview



This project presents a healthcare-focused Knowledge Graph implemented in Neo4j. The system models patient data, pharmacological knowledge, and rule-based reasoning to generate patient-specific clinical risk alerts.



The primary goal of this project is to demonstrate how Knowledge Graphs can support clinical decision support scenarios, particularly in detecting drug-drug interactions and contraindications based on patient context.



Graph Model

Node Types



Patient



Drug



Disease



Fact Layer (Patient Data)



(Patient)-\[:HAS\_DISEASE]->(Disease)



(Patient)-\[:TAKES\_DRUG {dose}]->(Drug)



This layer represents the real-world state of a patient.



Knowledge Layer (Domain Knowledge)



(Drug)-\[:INTERACTS\_WITH {severity, mechanism}]->(Drug)



(Drug)-\[:CONTRAINDICATED\_IN {severity, reason}]->(Disease)



This layer encodes pharmacological knowledge independent of any specific patient.



Inference Layer (Derived Relationships)



(Patient)-\[:DDI\_RISK]->(Drug)



(Patient)-\[:CONTRA\_ALERT]->(Drug)



These relationships are generated using rule-based reasoning.



Reasoning Logic

Drug-Drug Interaction Rule



If a patient takes two drugs and those drugs have an INTERACTS\_WITH relationship, the system generates DDI\_RISK edges for both drugs.



This models drug-drug interactions as a symmetric patient-specific clinical risk.



Contraindication Rule



If a patient has a disease and takes a drug that is contraindicated for that disease, the system generates a CONTRA\_ALERT relationship.



This allows the graph to detect unsafe drug-disease combinations.



Technologies



Neo4j



Cypher Query Language



Rule-based reasoning over graph structures



How to Run



Open Neo4j Desktop.



Create a local database.



Open the Query tool.



Copy and run the content of project.cypher.



The script creates nodes, relationships, and inference edges in sequence.



Purpose and Extension



This project serves as a conceptual prototype for healthcare knowledge graph research.

It can be extended with:



Real-world drug interaction datasets



Standard clinical vocabularies



Larger patient cohorts



Machine learning integration

