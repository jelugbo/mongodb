// test-mediasoup.js
const axios = require('axios');
const { io } = require('socket.io-client');

const API_URL = 'https://churchlify-api.7thcolonnade.com'; // change if different
const ROOM_ID = 'test-room-1';
const USER_ID = 'user123';

(async () => {
  try {
    // 1️⃣ Fetch TURN credentials
    const turnResp = await axios.get(`${API_URL}/chat/turn-credentials`);
    console.log('TURN credentials:', turnResp.data);

    // 2️⃣ Create room
    const roomResp = await axios.post(`${API_URL}/chat/rooms`, { roomId: ROOM_ID });
    console.log('Room creation response:', roomResp.data);

    // 3️⃣ Connect via Socket.io
    const socket = io(API_URL);

    socket.on('connect', () => {
      console.log('✅ Connected to Socket.io server:', socket.id);

      // Join room via WebSocket event
      socket.emit('joinRoom', { roomId: ROOM_ID, userId: USER_ID });
    });

    socket.on('joinedRoom', (data) => {
      console.log('✅ Joined room via WebSocket:', data);
    });

    socket.on('dataUpdated', (msg) => {
      console.log('Realtime update:', msg);
    });

    socket.on('disconnect', () => {
      console.log('❌ Disconnected from server');
    });

    // Keep the process alive for a bit to receive events
    setTimeout(() => {
      console.log('Test completed, closing socket...');
      socket.disconnect();
      process.exit(0);
    }, 15000); // 15 seconds
  } catch (err) {
    console.error('❌ Test failed:', err.response?.data || err.message);
  }
})();
