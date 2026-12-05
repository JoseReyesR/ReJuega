// (nuevo) Pruebas unitarias de reglas Firestore contra emulador local.
// (nuevo) Sin facturación, sin consola, sin tocar el proyecto real.
import { describe, it, before, after, beforeEach } from 'node:test';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import { readFileSync } from 'node:fs';
import { doc, getDoc, setDoc, updateDoc, collection, getDocs } from 'firebase/firestore';

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'rejuega-test-local',   // (nuevo) proyecto falso, solo local
    firestore: {
      rules: readFileSync('firestore.rules', 'utf8'),
      host: 'localhost',
      port: 8080,
    },
  });
});

after(async () => { await testEnv.cleanup(); });
beforeEach(async () => { await testEnv.clearFirestore(); });

// (nuevo) Sembrar usuarios con roles y datos base (bypass de reglas, como admin)
async function seed() {
  // ✅ Correcto
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users', 'uidDonante'), { uid: 'uidDonante', nombre: 'Don', correo: 'd@t.com', rol: 'Donante' });
    await setDoc(doc(db, 'users', 'uidGestor'),  { uid: 'uidGestor',  nombre: 'Ges', correo: 'g@t.com', rol: 'Gestor' });
    await setDoc(doc(db, 'users', 'uidAdmin'),   { uid: 'uidAdmin',   nombre: 'Adm', correo: 'a@t.com', rol: 'Administrador' });
    await setDoc(doc(db, 'donations', 'don1'), { uid: 'uidDonante', estadoTrazabilidad: 'Pendiente', nombre: 'Oso' });
    await setDoc(doc(db, 'donations', 'don2'), { uid: 'uidDonante', estadoTrazabilidad: 'Aprobado',  nombre: 'Carro' });
    await setDoc(doc(db, 'notifications', 'not1'), { uidDestinatario: 'uidDonante', leido: false });
  });
}

const donante = () => testEnv.authenticatedContext('uidDonante').firestore();
const gestor  = () => testEnv.authenticatedContext('uidGestor').firestore();
const admin   = () => testEnv.authenticatedContext('uidAdmin').firestore();

describe('Reglas Firestore ReJuega', () => {
  it('01 Donante lee su propio perfil', async () => {
    await seed();
    await assertSucceeds(getDoc(doc(donante(), 'users', 'uidDonante')));
  });
  it('02 Donante NO lee perfil ajeno', async () => {
    await seed();
    await assertFails(getDoc(doc(donante(), 'users', 'uidGestor')));
  });
  it('03 Admin lee cualquier perfil', async () => {
    await seed();
    await assertSucceeds(getDoc(doc(admin(), 'users', 'uidDonante')));
  });
  it('04 Donante NO crea campañas', async () => {
    await seed();
    await assertFails(setDoc(doc(donante(), 'campaigns', 'c1'), { titulo: 'x', estado: 'Activa' }));
  });
  it('05 Gestor SÍ crea campañas', async () => {
    await seed();
    await assertSucceeds(setDoc(doc(gestor(), 'campaigns', 'c1'), { titulo: 'x', estado: 'Activa' }));
  });
  it('06 Admin SÍ crea campañas', async () => {
    await seed();
    await assertSucceeds(setDoc(doc(admin(), 'campaigns', 'c2'), { titulo: 'y', estado: 'Activa' }));
  });
  it('07 Donante edita su donación Pendiente', async () => {
    await seed();
    await assertSucceeds(updateDoc(doc(donante(), 'donations', 'don1'), { nombre: 'Oso Grande' }));
  });
  it('08 Donante NO edita donación Aprobada', async () => {
    await seed();
    await assertFails(updateDoc(doc(donante(), 'donations', 'don2'), { nombre: 'Hack' }));
  });
  it('09 Gestor NO cambia roles', async () => {
    await seed();
    await assertFails(updateDoc(doc(gestor(), 'users', 'uidDonante'), { rol: 'Administrador' }));
  });
  it('10 Admin SÍ cambia roles', async () => {
    await seed();
    await assertSucceeds(updateDoc(doc(admin(), 'users', 'uidDonante'), { rol: 'Gestor' }));
  });
  it('11 Sin sesión: todo denegado', async () => {
    await seed();
    await assertFails(getDocs(collection(testEnv.unauthenticatedContext().firestore(), 'campaigns')));
  });
  it('12 Donante marca su notificación como leída', async () => {
    await seed();
    await assertSucceeds(updateDoc(doc(donante(), 'notifications', 'not1'), { leido: true }));
  });
});