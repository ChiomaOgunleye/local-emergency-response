## Overview

This PR introduces the emergency response hub smart contract enabling coordinated community emergency response through volunteer management, resource allocation, and rapid incident coordination.

## Changes

### Smart Contract: emergency-response-hub

A comprehensive Clarity smart contract (471 lines) managing the complete emergency response ecosystem:

**Core Features:**
- Emergency volunteer registration with certification tracking
- Incident reporting and response coordination
- Emergency resource inventory and deployment
- Training program management with certification issuance
- Response tracking and after-action recording

**Key Functions:**
- `register-volunteer`: Register with certifications (first aid, CPR, EMT, search & rescue, disaster response)
- `update-availability`: Control volunteer response availability
- `report-incident`: Report emergencies with severity and location
- `respond-to-incident`: Certified volunteers respond to active incidents
- `record-response-actions`: Document actions taken during response
- `resolve-incident`: Mark incidents as resolved
- `register-resource`: Track emergency equipment (AEDs, first aid kits, supplies)
- `deploy-resource`: Allocate resources to active incidents
- `return-resource`: Return resources after use
- `create-training-program`: Schedule emergency response training
- `enroll-in-training`: Sign up for certification programs
- `complete-training`: Issue certifications upon successful completion
- `close-incident`: Final closure of resolved incidents

**Data Structures:**
- Emergency volunteers with certifications and expiration tracking
- Incident records with status progression (reported → responding → resolved → closed)
- Resource inventory with availability and maintenance tracking
- Training programs with enrollment management
- Response records documenting volunteer actions
- Resource deployment tracking

**Certification Management:**
- Five certification types with expiration tracking
- Training completion with scoring (70% passing grade)
- Automatic certification renewal upon successful training
- Certification verification before incident response

**Resource Management:**
- Five resource types (AED, first aid kit, supplies, communication, transport)
- Location-based resource tracking
- Deployment and return workflow
- Maintenance and expiration monitoring

## Testing

Contract passes `clarinet check` with valid syntax (24 warnings for unchecked input parameters are expected).

## Benefits

- Faster emergency response times in communities
- Coordinated volunteer responder network
- Transparent resource allocation
- Systematic training and certification
- Better preparedness and resilience
- Lives saved through rapid response
- Data-driven emergency planning
