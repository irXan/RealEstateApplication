importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.7.1/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: "AIzaSyDVJ7N7QJhFBFkdEk0xQOnzejngodfNuKM",
  authDomain: "myestate-project.firebaseapp.com",
  databaseURL: "https://myestate-project-default-rtdb.firebaseio.com",
  projectId: "myestate-project",
  storageBucket: "myestate-project.firebasestorage.app",
  messagingSenderId: "195218222315",
  appId: "1:195218222315:web:d63656f51f98bf4f09e2ae"
});

const messaging = firebase.messaging();