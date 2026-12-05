// Decomplexus (GEBAN-ERP) - ERP em AdvPL/X-Polio
// Copyright (C) 2026 Peder Munksgaard
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

// pqsign.go — assinatura ML-DSA-65 de requisicoes proxy->backend.
//
// Formato bit-compativel com o X-Polio (pkg/pqc.Sign + keystore v2):
//   - key file v2: Argon2id(t=3,m=256MiB,p=2,k=32) -> XChaCha20-Poly1305,
//     AAD = kind + "\x00" + algorithm, privada = seed de 32 bytes
//   - digest: SHA3-512("XPolio-PQC-Signature-v1" || 0x00 ||
//     len64be || alg || len64be || msg)
//   - payload canonico: METHOD + "\n" + PATH + "\n" + bodySHA256hex +
//     "\n" + ts_unix — o backend reproduz essa string com os metadados
//     __METHOD/__PATH/__BODY_SHA256 injetados pelo WSRestServer (5.1.1)
//     e os headers X-PQ-TS/X-PQ-Sig.
package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/base64"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"os"
	"strings"
	"time"

	"golang.org/x/crypto/argon2"
	"golang.org/x/crypto/chacha20poly1305"
	"golang.org/x/crypto/sha3"

	signschemes "github.com/cloudflare/circl/sign/schemes"
)

const (
	pqSignatureDomain = "XPolio-PQC-Signature-v1"
	pqAlg             = "ML-DSA-65"
)

// keyFileV2 espelha pkg/keystore.file.go (leitura apenas).
type keyFileV2 struct {
	Version   int    `json:"version"`
	Kind      string `json:"kind"`
	Algorithm string `json:"algorithm"`
	PublicKey string `json:"public_key"`
	KDF       *struct {
		Name     string `json:"name"`
		Salt     string `json:"salt"`
		Time     uint32 `json:"time"`
		MemoryMB uint32 `json:"memory_mb"`
		Threads  uint8  `json:"threads"`
	} `json:"kdf"`
	Secret *struct {
		AEAD       string `json:"aead"`
		Nonce      string `json:"nonce"`
		Ciphertext string `json:"ciphertext"`
	} `json:"secret"`
}

// pqSigner guarda a chave privada ML-DSA-65 ja derivada (unlock 1x no boot).
type pqSigner struct {
	sign func(digest []byte) ([]byte, error)
}

// loadPQSigner le o key file v2 em keyPath, destrava com a passphrase de
// passPath e retorna um signer pronto. Falha explicita: o proxy decide
// (modo degradado sem assinatura) fora daqui.
func loadPQSigner(keyPath, passPath string) (*pqSigner, error) {
	body, err := os.ReadFile(keyPath)
	if err != nil {
		return nil, fmt.Errorf("ler chave %s: %w", keyPath, err)
	}
	var kf keyFileV2
	if err := json.Unmarshal(body, &kf); err != nil {
		return nil, fmt.Errorf("key file invalido: %w", err)
	}
	if kf.Version != 2 || kf.KDF == nil || kf.Secret == nil {
		return nil, fmt.Errorf("key file %s nao e' v2 cifrado", keyPath)
	}
	if !strings.EqualFold(kf.Algorithm, pqAlg) {
		return nil, fmt.Errorf("algoritmo %s nao suportado (esperado %s)", kf.Algorithm, pqAlg)
	}

	pass, err := os.ReadFile(passPath)
	if err != nil {
		return nil, fmt.Errorf("ler passphrase %s: %w", passPath, err)
	}
	pass = bytes.TrimSpace(pass)
	if len(pass) == 0 {
		return nil, fmt.Errorf("passphrase vazia em %s", passPath)
	}

	salt, err := base64.StdEncoding.DecodeString(kf.KDF.Salt)
	if err != nil {
		return nil, fmt.Errorf("salt b64: %w", err)
	}
	nonce, err := base64.StdEncoding.DecodeString(kf.Secret.Nonce)
	if err != nil {
		return nil, fmt.Errorf("nonce b64: %w", err)
	}
	ct, err := base64.StdEncoding.DecodeString(kf.Secret.Ciphertext)
	if err != nil {
		return nil, fmt.Errorf("ciphertext b64: %w", err)
	}
	if kf.KDF.Name != "argon2id" || !strings.EqualFold(kf.Secret.AEAD, "xchacha20-poly1305") {
		return nil, fmt.Errorf("kdf/aead inesperados: %s/%s", kf.KDF.Name, kf.Secret.AEAD)
	}

	key := argon2.IDKey(pass, salt, kf.KDF.Time, kf.KDF.MemoryMB*1024, kf.KDF.Threads, 32)
	aead, err := chacha20poly1305.NewX(key)
	for i := range key {
		key[i] = 0
	}
	if err != nil {
		return nil, err
	}
	aad := []byte(kf.Kind + "\x00" + kf.Algorithm)
	seed, err := aead.Open(nil, nonce, ct, aad)
	if err != nil {
		return nil, fmt.Errorf("destravar chave (passphrase errada?): %w", err)
	}

	scheme := signschemes.ByName(pqAlg)
	if scheme == nil {
		return nil, fmt.Errorf("esquema %s nao registrado no circl", pqAlg)
	}
	_, sk := scheme.DeriveKey(seed)
	for i := range seed {
		seed[i] = 0
	}

	return &pqSigner{sign: func(digest []byte) ([]byte, error) {
		return scheme.Sign(sk, digest, nil), nil
	}}, nil
}

// pqDigest reproduz pkg/pqc.signatureMessage.
func pqDigest(alg string, msg []byte) []byte {
	h := sha3.New512()
	h.Write([]byte(pqSignatureDomain))
	h.Write([]byte{0})
	var n [8]byte
	binary.BigEndian.PutUint64(n[:], uint64(len(alg)))
	h.Write(n[:])
	h.Write([]byte(alg))
	binary.BigEndian.PutUint64(n[:], uint64(len(msg)))
	h.Write(n[:])
	h.Write(msg)
	return h.Sum(nil)
}

// signRequest monta o payload canonico e devolve (sig_b64, ts_unix, err).
// bodySHA256Hex: hex do sha256 do corpo cru — para GET/HEAD sem corpo usar
// o hash do vazio (e3b0c4...), simetrico ao __BODY_SHA256 do backend.
func (s *pqSigner) signRequest(method, path, bodySHA256Hex string) (string, string, error) {
	ts := fmt.Sprintf("%d", time.Now().Unix())
	payload := method + "\n" + path + "\n" + bodySHA256Hex + "\n" + ts
	sig, err := s.sign(pqDigest(pqAlg, []byte(payload)))
	if err != nil {
		return "", "", err
	}
	return base64.StdEncoding.EncodeToString(sig), ts, nil
}

// bodySHA256Hex calcula o componente do payload para um corpo de request.
func bodySHA256Hex(b []byte) string {
	sum := sha256.Sum256(b)
	return hex.EncodeToString(sum[:])
}
